#!/usr/bin/env bash
# Tests for pr-media, run against pr-media-fake-gh and local bare repos.
# Usage: pr_media_test.sh
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
media="$here/../pr-media"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

mkdir -p "$work/bin" "$work/gh"
ln -s "$here/pr-media-fake-gh" "$work/bin/gh"
export PATH="$work/bin:$PATH" FAKE_GH_DIR="$work/gh"
export GIT_AUTHOR_NAME=Tester GIT_AUTHOR_EMAIL=t@example.com GIT_COMMITTER_NAME=Tester GIT_COMMITTER_EMAIL=t@example.com

failures=0
passes=0

check() {
  local name="$1" expected="$2" actual="$3"
  if [ "$expected" = "$actual" ]; then
    passes=$((passes + 1))
  else
    failures=$((failures + 1))
    printf 'FAIL %s\n  expected: %s\n  actual:   %s\n' "$name" "$expected" "$actual"
  fi
}

# --- ui ---

printf 'lib/money.rb\napp/views/stays/show.html.erb\n' > "$work/gh/files.txt"
out="$("$media" ui 5 2>/dev/null)"
check "a PR touching a view is a UI PR and names the file" "0 app/views/stays/show.html.erb" "$? $out"

printf 'lib/money.rb\nspec/money_spec.rb\n' > "$work/gh/files.txt"
"$media" ui 5 >/dev/null 2>&1
check "a PR touching no view, component, style or copy is not a UI PR" "1" "$?"

for f in app/components/card.tsx web/src/Button.vue assets/site.scss config/locales/en.yml; do
  echo "$f" > "$work/gh/files.txt"
  "$media" ui 5 >/dev/null 2>&1
  check "$f makes a UI PR" "0" "$?"
done

FAKE_GH_FAIL=pulls/5/files "$media" ui 5 >/dev/null 2>&1
check "ui exits 2, not 1, when gh cannot list the files" "2" "$?"

# --- attach ---

# The checkouts name their remotes by GitHub URL, as real ones do, and git's
# insteadOf (in a global config of the test's own) points each URL at a local
# bare repo: acme.git is acme/app, the repo the fake gh names, and
# someone.git is a fork of it.
export GIT_CONFIG_GLOBAL="$work/gitconfig" GIT_CONFIG_NOSYSTEM=1
for repo in acme someone mirror; do git init -q --bare "$work/$repo.git"; done
git config --file "$work/gitconfig" url."$work/acme.git".insteadOf https://github.com/acme/app.git
git config --file "$work/gitconfig" url."$work/someone.git".insteadOf https://github.com/someone/app.git
git clone -q https://github.com/acme/app.git "$work/clone" 2>/dev/null
git -C "$work/clone" commit -q --allow-empty -m base
git -C "$work/clone" push -q origin HEAD 2>/dev/null
printf 'png-one' > "$work/desktop.png"
printf 'gif-two' > "$work/flow.gif"
printf 'webm-three' > "$work/flow.webm"
printf 'png-four' > "$work/mobile.png"
printf 'Fixes the card.\r\n\r\nCloses #4\r\n' > "$work/gh/body.txt"
echo 1111111111111111111111111111111111111111 > "$work/gh/head.txt"
# refs/pr-media/5 in bare repo $1 (acme by default), or nothing.
remote_ref() { git --git-dir="$work/${1:-acme}.git" rev-parse -q --verify refs/pr-media/5; }
# attach_from <dir> <file>...: attach from that checkout, with the captures
# taken at the PR's head. attach <file>...: the same from $work/clone.
attach_from() { local dir="$1"; shift; (cd "$dir" && "$media" attach 5 "$(cat "$work/gh/head.txt")" "$@"); }
attach() { attach_from "$work/clone" "$@"; }

head_before="$(git -C "$work/clone" rev-parse HEAD)"
attach "$work/desktop.png" "$work/flow.gif" "$work/flow.webm" >/dev/null 2>&1
check "attach succeeds" "0" "$?"
first="$(remote_ref)"
check "attach pushes a commit to refs/pr-media/5" "yes" "$([ -n "$first" ] && echo yes || echo no)"
check "attach pushes no branch" "" "$(git -C "$work/clone" ls-remote --heads origin | grep -v "$head_before")"
git -C "$work/clone" fetch -q origin refs/pr-media/5
check "the first publish is an orphan commit" "1" "$(git -C "$work/clone" rev-list --count "$first")"
check "the commit holds the files" "png-one|webm-three" \
  "$(git -C "$work/clone" show "$first:desktop.png")|$(git -C "$work/clone" show "$first:flow.webm")"
check "attach leaves the checkout alone" "$head_before|" \
  "$(git -C "$work/clone" rev-parse HEAD)|$(git -C "$work/clone" status --porcelain)"
body="$(cat "$work/gh/body.txt")"
check "the body keeps its own text" "yes" "$(grep -qF "Closes #4" <<<"$body" && echo yes || echo no)"
check "a screenshot renders inline from the commit" "yes" \
  "$(grep -qF "![desktop.png](https://github.com/acme/app/raw/$first/desktop.png)" <<<"$body" && echo yes || echo no)"
check "a GIF renders inline" "yes" \
  "$(grep -qF "![flow.gif](https://github.com/acme/app/raw/$first/flow.gif)" <<<"$body" && echo yes || echo no)"
check "a video is a link beside it, not an image" "yes|no" \
  "$(grep -qF "[flow.webm](https://github.com/acme/app/raw/$first/flow.webm)" <<<"$body" && echo yes || echo no)|$(grep -qF "![flow.webm]" <<<"$body" && echo yes || echo no)"
check "the section names the commit the captures were taken at" "yes" \
  "$(grep -qxF "Head: 1111111111111111111111111111111111111111" <<<"$body" && echo yes || echo no)"

# GitHub returns bodies with CRLF line ends; the section must still be found.
# From a checkout that never fetched the ref, so the previous publish must be
# fetched before chaining on it. --no-local copies objects instead of
# hardlinking them, so the first publish is not already there.
sed 's/$/\r/' "$work/gh/body.txt" > "$work/crlf" && mv "$work/crlf" "$work/gh/body.txt"
echo 2222222222222222222222222222222222222222 > "$work/gh/head.txt"
git clone -q --no-local https://github.com/acme/app.git "$work/other" 2>/dev/null
attach_from "$work/other" "$work/mobile.png" >/dev/null 2>&1
check "a second attach from another clone succeeds" "0" "$?"
second="$(remote_ref)"
git -C "$work/clone" fetch -q origin refs/pr-media/5
check "a second publish is chained on the first, so its links keep working" "$first" \
  "$(git -C "$work/clone" rev-parse "$second^")"
body="$(cat "$work/gh/body.txt")"
check "the section names the new head, not the old" "1|0" \
  "$(grep -cxF "Head: 2222222222222222222222222222222222222222" <<<"$body")|$(grep -c "1111111111111111111111111111111111111111" <<<"$body")"
check "a second attach replaces the section in a CRLF body instead of adding one" "1" \
  "$(grep -c "^## Screenshots" <<<"$body")"
check "the section now shows the new file" "yes|no" \
  "$(grep -qF "raw/$second/mobile.png" <<<"$body" && echo yes || echo no)|$(grep -qF "desktop.png" <<<"$body" && echo yes || echo no)"

# save, then unchanged: whether attach left the refs of acme and its fork and
# the body as saved.
save() { saved="$(remote_ref)"; saved_fork="$(remote_ref someone)"; cp "$work/gh/body.txt" "$work/body.saved"; }
unchanged() {
  [ "$(remote_ref)" = "$saved" ] && [ "$(remote_ref someone)" = "$saved_fork" ] &&
    cmp -s "$work/body.saved" "$work/gh/body.txt" && echo yes || echo no
}
save

GIT_AUTHOR_NAME="" attach "$work/desktop.png" >/dev/null 2>&1
check "a failed commit exits 2" "2" "$?"
check "a failed commit leaves the remote ref and the body alone" "yes" "$(unchanged)"

FAKE_GH_FAIL="repo view" attach "$work/desktop.png" >/dev/null 2>&1
check "attach exits 2 when gh cannot name the repo" "2" "$?"
check "and pushes and edits nothing" "yes" "$(unchanged)"

FAKE_GH_EMPTY_REPO=1 attach "$work/desktop.png" >/dev/null 2>&1
check "attach exits 2 when gh names no repo" "2" "$?"
check "and pushes and edits nothing" "yes" "$(unchanged)"

FAKE_GH_FAIL="json body" attach "$work/desktop.png" >/dev/null 2>&1
check "attach exits 2 when gh cannot read the body" "2" "$?"
check "and pushes and edits nothing" "yes" "$(unchanged)"

FAKE_GH_FAIL="headRefOid" attach "$work/desktop.png" >/dev/null 2>&1
check "attach exits 2 when gh cannot read the PR's head" "2" "$?"
check "and pushes and edits nothing" "yes" "$(unchanged)"

# A commit landed on the PR after the captures were taken.
echo 3333333333333333333333333333333333333333 > "$work/gh/head.txt"
err="$(cd "$work/clone" && "$media" attach 5 2222222222222222222222222222222222222222 "$work/desktop.png" 2>&1 >/dev/null)"
check "attach exits 2 when the PR's head is not the commit the captures were taken at" "2" "$?"
check "and pushes and edits nothing" "yes" "$(unchanged)"
check "and names the PR's head to capture again at" "yes" \
  "$(grep -qF 3333333333333333333333333333333333333333 <<<"$err" && echo yes || echo no)"
echo 2222222222222222222222222222222222222222 > "$work/gh/head.txt"

for bad in "no sha, as before" "a short sha"; do
  case "$bad" in
    "no sha, as before") set -- "$work/desktop.png" "$work/mobile.png" ;;
    "a short sha") set -- 2222222 "$work/desktop.png" ;;
  esac
  save
  err="$(cd "$work/clone" && "$media" attach 5 "$@" 2>&1 >/dev/null)"
  check "attach exits 2 on $bad" "2" "$?"
  check "and pushes and edits nothing" "yes" "$(unchanged)"
  check "and prints the usage" "yes" "$(grep -qF "attach <pr> <sha> <file>..." <<<"$err" && echo yes || echo no)"
done

mkdir -p "$work/a" "$work/b"
printf 'a-shot' > "$work/a/shot.png"
printf 'b-shot' > "$work/b/shot.png"
attach "$work/a/shot.png" "$work/b/shot.png" >/dev/null 2>&1
check "attach exits 2 when two files share a name" "2" "$?"
check "and pushes and edits nothing" "yes" "$(unchanged)"

# acme/app's URL rewritten to a path that doesn't exist, as for a remote that
# can't be reached.
git config --file "$work/gitconfig-lost" url."$work/lost.git".insteadOf https://github.com/acme/app.git
GIT_CONFIG_GLOBAL="$work/gitconfig-lost" attach "$work/desktop.png" >/dev/null 2>&1
check "attach exits 2 when it cannot reach the PR's repo" "2" "$?"
check "and pushes and edits nothing" "yes" "$(unchanged)"

printf '#!/bin/sh\nexit 1\n' > "$work/acme.git/hooks/pre-receive"
chmod +x "$work/acme.git/hooks/pre-receive"
attach "$work/desktop.png" >/dev/null 2>&1
check "attach exits 2 when the remote refuses the push" "2" "$?"
check "and edits nothing" "yes" "$(unchanged)"
rm "$work/acme.git/hooks/pre-receive"

for bad in "start with no end" "two sections" "end before start"; do
  case "$bad" in
    "start with no end") printf 'Fixes it.\n<!-- pr-media:start -->\nold\n\nCloses #4\n' ;;
    "two sections") printf '<!-- pr-media:start -->\na\n<!-- pr-media:end -->\n<!-- pr-media:start -->\nb\n<!-- pr-media:end -->\nCloses #4\n' ;;
    "end before start") printf 'Fixes it.\n<!-- pr-media:end -->\nmiddle\n<!-- pr-media:start -->\nCloses #4\n' ;;
  esac > "$work/gh/body.txt"
  save
  attach "$work/desktop.png" >/dev/null 2>&1
  check "attach exits 2 on a body with $bad" "2" "$?"
  check "and pushes and edits nothing" "yes" "$(unchanged)"
done

printf 'Fixes it.\n\nCloses #4\n' > "$work/gh/body.txt"
save
FAKE_GH_FAIL="pr edit" attach "$work/desktop.png" >/dev/null 2>&1
check "attach exits 2 when gh cannot write the body" "2" "$?"
check "after the push: the ref moved and the body is unchanged" "yes|yes" \
  "$([ "$(remote_ref)" != "$saved" ] && echo yes || echo no)|$(cmp -s "$work/body.saved" "$work/gh/body.txt" && echo yes || echo no)"

printf 'Fixes it.\n\n<!-- pr-media:start -->\nold section\n<!-- pr-media:end -->\n\nTrailer line\n' > "$work/gh/body.txt"
attach "$work/desktop.png" >/dev/null 2>&1
body="$(cat "$work/gh/body.txt")"
check "replacing a section keeps the text after it and drops the old section" "yes|no" \
  "$(grep -qxF "Trailer line" <<<"$body" && echo yes || echo no)|$(grep -qF "old section" <<<"$body" && echo yes || echo no)"

# attach keeps its scratch files in a temp dir, and removes it however it ends.
mkdir "$work/tmp-ok" "$work/tmp-failed"
TMPDIR="$work/tmp-ok" attach "$work/desktop.png" >/dev/null 2>&1
status=$?
check "a successful attach removes its temp dir" "0|" "$status|$(ls -A "$work/tmp-ok")"
TMPDIR="$work/tmp-failed" FAKE_GH_FAIL="pr edit" attach "$work/desktop.png" >/dev/null 2>&1
status=$?
check "a failed attach removes its temp dir" "2|" "$status|$(ls -A "$work/tmp-failed")"

# A fork-style clone: origin is someone's fork, upstream is acme/app, the
# repo gh names. The media go to upstream and the links name acme/app.
git init -q "$work/fork"
git -C "$work/fork" remote add origin https://github.com/someone/app.git
git -C "$work/fork" remote add upstream https://github.com/acme/app.git
save
attach_from "$work/fork" "$work/mobile.png" >/dev/null 2>&1
check "attach from a fork-style clone succeeds" "0" "$?"
forked="$(remote_ref)"
check "it pushes to the remote for the PR's repo, not to origin" "yes|yes" \
  "$([ -n "$forked" ] && [ "$forked" != "$saved" ] && echo yes || echo no)|$([ "$(remote_ref someone)" = "$saved_fork" ] && echo yes || echo no)"
check "and its links name the PR's repo" "yes" \
  "$(grep -qF "![mobile.png](https://github.com/acme/app/raw/$forked/mobile.png)" "$work/gh/body.txt" && echo yes || echo no)"

# A checkout whose only remote is the fork.
git init -q "$work/stray"
git -C "$work/stray" remote add origin https://github.com/someone/app.git
save
attach_from "$work/stray" "$work/desktop.png" >/dev/null 2>&1
check "attach exits 2 from a checkout with no remote for the PR's repo" "2" "$?"
check "and pushes and edits nothing" "yes" "$(unchanged)"

# The repo is found in ssh URLs too, and whatever their case.
for url in git@github.com:Acme/App.git ssh://git@github.com/ACME/app; do
  git config --file "$work/gitconfig" --add url."$work/acme.git".insteadOf "$url"
  rm -rf "$work/form"
  git init -q "$work/form"
  git -C "$work/form" remote add origin "$url"
  save
  attach_from "$work/form" "$work/desktop.png" >/dev/null 2>&1
  status=$?
  check "attach pushes to a remote whose URL is $url" "0|yes" \
    "$status|$([ "$(remote_ref)" != "$saved" ] && echo yes || echo no)"
done

# Two remotes name acme/app; mirror sorts first, but origin wins.
git config --file "$work/gitconfig" url."$work/mirror.git".insteadOf ssh://git@github.com/acme/app.git
git init -q "$work/both"
git -C "$work/both" remote add mirror ssh://git@github.com/acme/app.git
git -C "$work/both" remote add origin https://github.com/acme/app.git
save
attach_from "$work/both" "$work/desktop.png" >/dev/null 2>&1
status=$?
check "with two remotes for the PR's repo, attach pushes to origin" "0|yes|" \
  "$status|$([ "$(remote_ref)" != "$saved" ] && echo yes || echo no)|$(remote_ref mirror)"

attach "$work/missing.png" >/dev/null 2>&1
check "attach exits 2 on a missing file" "2" "$?"
printf 'x' > "$work/has space.png"
attach "$work/has space.png" >/dev/null 2>&1
check "attach exits 2 on a file name that would need escaping in a URL" "2" "$?"

"$media" bogus >/dev/null 2>&1
check "an unknown command exits 2" "2" "$?"

echo "$passes passed, $failures failed"
[ "$failures" -eq 0 ]
