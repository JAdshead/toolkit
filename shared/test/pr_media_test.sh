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
ln -s "$here/pr-media-fake-ssh" "$work/bin/ssh"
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

for f in app/javascript/controllers/menu_controller.js frontend/src/menu.ts client/lib/menu.mjs; do
  echo "$f" > "$work/gh/files.txt"
  "$media" ui 5 >/dev/null 2>&1
  check "$f, a script under a front-end folder, makes a UI PR" "0" "$?"
done

for f in src/server/api.ts packages/api/src/client/http.ts server/controllers/auth.ts app/controllers/users_controller.rb lib/javascript_helper.js; do
  echo "$f" > "$work/gh/files.txt"
  "$media" ui 5 >/dev/null 2>&1
  check "$f is not a UI PR" "1" "$?"
done

FAKE_GH_FAIL=pulls/5/files "$media" ui 5 >/dev/null 2>&1
check "ui exits 2, not 1, when gh cannot list the files" "2" "$?"

# --- attach ---

# The checkouts name their remotes by GitHub URL, as real ones do, and git's
# insteadOf (in a global config of the test's own) points each URL at a local
# bare repo: acme.git is acme/app, the repo the fake gh names, and
# someone.git is a fork of it.
export GIT_CONFIG_GLOBAL="$work/gitconfig" GIT_CONFIG_NOSYSTEM=1
for repo in acme someone mirror gitlab; do git init -q --bare "$work/$repo.git"; done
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
check "the media commit's message names it too" "Media for PR 5 at 1111111111111111111111111111111111111111" \
  "$(git --git-dir="$work/acme.git" log -1 --format=%B "$first")"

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

err="$(FAKE_GH_EMPTY_REPO=1 attach "$work/desktop.png" 2>&1 >/dev/null)"
status=$?
check "attach exits 2 when gh names no repo, and says so" "2|yes" \
  "$status|$(grep -qF "could not name the repo" <<<"$err" && echo yes || echo no)"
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
err="$(GIT_CONFIG_GLOBAL="$work/gitconfig-lost" attach "$work/desktop.png" 2>&1 >/dev/null)"
check "attach exits 2 when it cannot reach the PR's repo, and says so" "2|yes" \
  "$?|$(grep -qF "could not reach" <<<"$err" && echo yes || echo no)"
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

# The repo is found in ssh URLs too, whatever their case, and in https URLs
# with a user name, password or token, or a trailing slash.
for url in git@github.com:Acme/App.git ssh://git@github.com/ACME/app https://someuser@github.com/acme/app.git \
  https://x-access-token:secret@github.com/acme/app.git https://github.com/acme/app/; do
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

# An ssh remote counts by the host ssh connects to, which ssh config can set:
# an alias for github.com, as with several GitHub accounts, or github.com
# over the https port, which GitHub serves as ssh.github.com.
for case in "git@github-work:acme/app.git github-work=github.com" "ssh://git@github-work/acme/app github-work=github.com" \
  "git@github.com:acme/app.git github.com=ssh.github.com"; do
  url="${case% *}" hosts="${case#* }"
  git config --file "$work/gitconfig" --add url."$work/acme.git".insteadOf "$url"
  rm -rf "$work/form"
  git init -q "$work/form"
  git -C "$work/form" remote add origin "$url"
  save
  FAKE_SSH_HOSTS="$hosts" attach_from "$work/form" "$work/desktop.png" >/dev/null 2>&1
  status=$?
  check "attach pushes to a remote whose URL is $url when ssh config has $hosts" "0|yes" \
    "$status|$([ "$(remote_ref)" != "$saved" ] && echo yes || echo no)"
done
# Never to another host, even for github.com: $work/form's URL is now
# git@github.com:acme/app.git.
save
err="$(FAKE_SSH_HOSTS=github.com=gitlab.com attach_from "$work/form" "$work/desktop.png" 2>&1 >/dev/null)"
check "attach exits 2 when ssh config sends github.com to another host" "2|yes|yes" \
  "$?|$(unchanged)|$(grep -qF "no remote of this checkout points at acme/app" <<<"$err" && echo yes || echo no)"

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

# origin is a mirror on another host with the same owner/repo path. The links
# name github.com, so attach pushes to the github.com remote, not origin.
git config --file "$work/gitconfig" url."$work/gitlab.git".insteadOf git@gitlab.com:acme/app.git
git config --file "$work/gitconfig" --add url."$work/acme.git".insteadOf git@github.com:acme/app.git
git init -q "$work/mirrored"
git -C "$work/mirrored" remote add origin git@gitlab.com:acme/app.git
git -C "$work/mirrored" remote add github git@github.com:acme/app.git
save
attach_from "$work/mirrored" "$work/desktop.png" >/dev/null 2>&1
status=$?
check "with origin on another host, attach pushes to the github.com remote" "0|yes|" \
  "$status|$([ "$(remote_ref)" != "$saved" ] && echo yes || echo no)|$(remote_ref gitlab)"

# origin's first URL is the mirror and its last is github.com: git fetches
# from the first and pushes to both, so it is no remote for the PR's repo.
git init -q "$work/twourls"
git -C "$work/twourls" remote add origin git@gitlab.com:acme/app.git
git -C "$work/twourls" config --add remote.origin.url git@github.com:acme/app.git
save
attach_from "$work/twourls" "$work/desktop.png" >/dev/null 2>&1
status=$?
check "attach exits 2 when the only remote for the PR's repo has a URL on another host first" "2|yes|" \
  "$status|$(unchanged)|$(remote_ref gitlab)"

attach "$work/missing.png" >/dev/null 2>&1
check "attach exits 2 on a missing file" "2" "$?"
printf 'x' > "$work/has space.png"
attach "$work/has space.png" >/dev/null 2>&1
check "attach exits 2 on a file name that would need escaping in a URL" "2" "$?"

# --- check ---

sha_a=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
sha_b=bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
# check_from <dir> <arg>...: run `check 5 <arg>...` from that checkout, setting
# status, out (stdout) and err (stderr). check_at: the same from $work/clone.
check_from() {
  local dir="$1"; shift
  out="$(cd "$dir" && "$media" check 5 "$@" 2>"$work/err")"
  status=$?
  err="$(cat "$work/err")"
}
check_at() { check_from "$work/clone" "$@"; }
# Whether check printed exactly one non-empty line, its reason.
one_line() { [ -n "$out" ] && [ "$(wc -l <<<"$out")" -eq 1 ] && echo yes || echo no; }
said() { grep -qF -- "$1" <<<"$out" && echo yes || echo no; }
# fresh <sha> <file>...: a body with no section, the PR's head at <sha>, and a
# real attach of the files captured there.
fresh() {
  local sha="$1"; shift
  printf 'Fixes the card.\r\n\r\nCloses #4\r\n' > "$work/gh/body.txt"
  echo "$sha" > "$work/gh/head.txt"
  attach "$@" >/dev/null 2>&1 || { echo "setup: attach at $sha failed"; exit 1; }
}
edit_body() { sed "$1" "$work/gh/body.txt" > "$work/body.new" && mv "$work/body.new" "$work/gh/body.txt"; }
# Add a line to the end of the body's Screenshots section, as a hand edit would.
add_to_section() {
  awk -v line="$1" '$0 == "<!-- pr-media:end -->" { print line } { print }' "$work/gh/body.txt" > "$work/body.new" &&
    mv "$work/body.new" "$work/gh/body.txt"
}
# Replace the body's line $1 with $2, as a hand edit would.
replace_line() {
  awk -v old="$1" -v new="$2" '$0 == old { $0 = new } { print }' "$work/gh/body.txt" > "$work/body.new" &&
    mv "$work/body.new" "$work/gh/body.txt"
}
# urls <file>...: the URL of each file in the tip of acme's refs/pr-media/5,
# one per line.
urls() { local f; for f in "$@"; do echo "https://github.com/acme/app/raw/$(remote_ref)/$f"; done; }

fresh "$sha_a" "$work/desktop.png" "$work/flow.gif" "$work/flow.webm"
check_at "$sha_a"
check "check passes right after an attach at the PR's head" "0" "$status"
check "and prints the URL of each file in the ref's tip, one per line" "$(urls desktop.png flow.gif flow.webm)" "$out"

# From a clone that has never fetched refs/pr-media/5, so check must fetch the
# tip to read it, and changes nothing while it does.
git clone -q --no-local https://github.com/acme/app.git "$work/viewer" 2>/dev/null
viewer_head="$(git -C "$work/viewer" rev-parse HEAD)"
save
check_from "$work/viewer" "$sha_a"
check "check passes from a clone that never fetched the ref" "0" "$status"
check "check pushes nothing and leaves the body alone" "yes" "$(unchanged)"
check "check leaves the checkout's HEAD, index and working tree alone" "$viewer_head|" \
  "$(git -C "$work/viewer" rev-parse HEAD)|$(git -C "$work/viewer" status --porcelain)"

sed 's/$/\r/' "$work/gh/body.txt" > "$work/crlf" && mv "$work/crlf" "$work/gh/body.txt"
check_at "$sha_a"
check "check passes on a CRLF body, as GitHub returns it" "0" "$status"

printf 'Fixes the card.\r\n\r\nCloses #4\r\n' > "$work/gh/body.txt"
check_at "$sha_a"
check "check exits 1 on a body with no Screenshots section, with a one-line reason" "1|yes" "$status|$(one_line)"

# The ref's tip was captured at b, but the section's Head line says a, or
# there is none.
fresh "$sha_b" "$work/desktop.png"
edit_body "s/^Head: $sha_b\$/Head: $sha_a/"
check_at "$sha_b"
check "check exits 1 when the section's Head line names another commit" "1|yes" "$status|$(one_line)"
fresh "$sha_b" "$work/desktop.png"
edit_body '/^Head: /d'
check_at "$sha_b"
check "check exits 1 when the section has no Head line" "1|yes" "$status|$(one_line)"

# Attached at a, then the PR's head moved to b and someone edited the Head
# line to match: the links still point at the tip, but it shows a.
fresh "$sha_a" "$work/desktop.png"
echo "$sha_b" > "$work/gh/head.txt"
edit_body "s/^Head: $sha_a\$/Head: $sha_b/"
check_at "$sha_b"
check "check exits 1 when the ref's tip was captured at another commit" "1|yes" "$status|$(one_line)"

# The forgery from #76: a hand-written section with a matching Head line,
# linking to a commit that isn't the ref's tip, under a name the tip has too.
# First an older publish, even one captured at the same commit; then a commit
# pushed to a fork, whose objects GitHub serves under the parent repo's URL.
fresh "$sha_a" "$work/desktop.png"
older="$(remote_ref)"
fresh "$sha_a" "$work/desktop.png"
git init -q "$work/forger"
printf 'fake-shot' > "$work/forger/desktop.png"
git -C "$work/forger" add desktop.png
git -C "$work/forger" commit -q -m "Media for PR 5 at $sha_a"
git -C "$work/forger" push -q https://github.com/someone/app.git HEAD:refs/pr-media/5 2>/dev/null
forked="$(git -C "$work/forger" rev-parse HEAD)"
for target in "$older" "$forked"; do
  link="https://github.com/acme/app/raw/$target/desktop.png"
  printf 'Fixes the card.\n\n<!-- pr-media:start -->\n## Screenshots\n\nHead: %s\n\n![desktop.png](%s)\n<!-- pr-media:end -->\n' \
    "$sha_a" "$link" > "$work/gh/body.txt"
  save
  check_at "$sha_a"
  case "$target" in "$older") what="an older publish" ;; *) what="a fork's commit" ;; esac
  check "check exits 1 on a hand-written section with a matching Head line linking to $what, and names the link" \
    "1|yes|yes" "$status|$(one_line)|$(said "$link")"
  check "and pushes and edits nothing" "yes" "$(unchanged)"
done

fresh "$sha_a" "$work/desktop.png"
link="https://github.com/acme/app/raw/$(remote_ref)/ghost.png"
add_to_section "![ghost.png]($link)"
check_at "$sha_a"
check "check exits 1 on a link to a file not in the tip, and names it" "1|yes|yes" "$status|$(one_line)|$(said "$link")"

# A real section with something else added to it, which would also show.
for extra in "[notes](https://example.com/notes)" "![desktop.png](https://example.com/desktop.png)" \
  '<img src="https://example.com/fake.png">'; do
  fresh "$sha_a" "$work/desktop.png"
  add_to_section "$extra"
  check_at "$sha_a"
  check "check exits 1 on an otherwise good section that also has $extra, and names it" "1|yes|yes" \
    "$status|$(one_line)|$(said "$extra")"
done
# The same on the real link's own line, after it and before it.
for where in after before; do
  fresh "$sha_a" "$work/desktop.png"
  real="![desktop.png]($(urls desktop.png))"
  case "$where" in
    after) line="$real ![fake.png](https://example.com/fake.png)" ;;
    before) line="<img src=\"https://example.com/fake.png\"> $real" ;;
  esac
  replace_line "$real" "$line"
  check_at "$sha_a"
  check "check exits 1 on a real link with more markup $where it on its line, and names the line" "1|yes|yes" \
    "$status|$(one_line)|$(said "$line")"
done

fresh "$sha_a" "$work/desktop.png"
edit_body '/^!\[desktop\.png\]/d'
check_at "$sha_a"
check "check exits 1 on a section with no links, and prints only its reason" \
  "1|PR 5's Screenshots section has no links" "$status|$out"

# What the user signs off is the list check prints on exit 0: every file in
# the tip, in the tip's order, read from the tip and never from the body,
# which anyone who can edit it controls.
fresh "$sha_a" "$work/mobile.png" "$work/desktop.png"
check_at "$sha_a"
check "check lists the tip's files in the tip's order, not the section's" "0|$(urls desktop.png mobile.png)" "$status|$out"
edit_body '/^!\[mobile\.png\]/d'
check_at "$sha_a"
check "check passes a section that leaves out a file in the tip, and still lists it" \
  "0|$(urls desktop.png mobile.png)" "$status|$out"
# A fork's author writes their own heading with a fake image above an empty
# section folded into <details>, and another fake just after it. attach fills
# the section and keeps the rest.
printf 'Fixes the card.\n\n## Screenshots\n\n![desktop.png](https://example.com/fake.png)\n\n<details>\n<!-- pr-media:start -->\n<!-- pr-media:end -->\n</details>\n\n![mobile.png](https://example.com/fake-mobile.png)\n' \
  > "$work/gh/body.txt"
echo "$sha_a" > "$work/gh/head.txt"
attach "$work/desktop.png" >/dev/null 2>&1 || { echo "setup: attach into the folded section failed"; exit 1; }
check_at "$sha_a"
check "check lists only the tip's files when the body shows fakes outside the section" "0|$(urls desktop.png)" "$status|$out"

# From a checkout whose origin is a mirror on another host, check reads the
# tip from the github.com remote, and a section linking to the mirror's tip
# fails.
fresh "$sha_a" "$work/desktop.png"
check_from "$work/mirrored" "$sha_a"
check "with origin on another host, check reads the github.com remote's tip" "0|$(urls desktop.png)" "$status|$out"
git -C "$work/forger" push -q git@gitlab.com:acme/app.git +HEAD:refs/pr-media/5 2>/dev/null
link="https://github.com/acme/app/raw/$forked/desktop.png"
printf 'Fixes the card.\n\n<!-- pr-media:start -->\n## Screenshots\n\nHead: %s\n\n![desktop.png](%s)\n<!-- pr-media:end -->\n' \
  "$sha_a" "$link" > "$work/gh/body.txt"
check_from "$work/mirrored" "$sha_a"
check "and exits 1 on a section linking to the mirror's tip" "1|yes" "$status|$(said "$link")"
# A remote whose first URL is the mirror would read the mirror's tip.
check_from "$work/twourls" "$sha_a"
check "check exits 2 when the only remote for the PR's repo has a URL on another host first" "2|yes" \
  "$status|$(grep -qF "acme/app" <<<"$err" && echo yes || echo no)"
# From a checkout whose remote's host is an ssh alias for github.com.
git init -q "$work/alias"
git -C "$work/alias" remote add origin git@github-work:acme/app.git
fresh "$sha_a" "$work/desktop.png"
FAKE_SSH_HOSTS=github-work=github.com check_from "$work/alias" "$sha_a"
check "check passes from a checkout whose remote's host is an ssh alias for github.com" "0|$(urls desktop.png)" "$status|$out"

# The checkout still has the objects, but the remote has no ref.
fresh "$sha_a" "$work/desktop.png"
git --git-dir="$work/acme.git" update-ref -d refs/pr-media/5
check_at "$sha_a"
check "check exits 1 when the remote has no refs/pr-media/5" "1|yes" "$status|$(one_line)"

# The remote lists refs/pr-media/5, but at a commit it doesn't have, so
# ls-remote works and the fetch fails: exit 2 with the reason, never git's own
# code, which ship-pr would not read as an error.
printf '%s\n' cccccccccccccccccccccccccccccccccccccccc > "$work/acme.git/refs/pr-media/5"
check_at "$sha_a"
check "check exits 2 when it cannot fetch the ref's tip, and says so" "2|yes" \
  "$status|$(grep -qF "could not fetch" <<<"$err" && echo yes || echo no)"
err="$(attach "$work/desktop.png" 2>&1 >/dev/null)"
check "attach exits 2 when it cannot fetch the ref it chains on, and says so" "2|yes" \
  "$?|$(grep -qF "could not fetch" <<<"$err" && echo yes || echo no)"
rm "$work/acme.git/refs/pr-media/5"

# gh may name the repo in another case than the remote's URL has (on GitHub,
# gh prints owner and repo as the repo spells them). The remote still
# matches, and the links name the repo as gh does.
printf 'Fixes the card.\r\n\r\nCloses #4\r\n' > "$work/gh/body.txt"
echo "$sha_a" > "$work/gh/head.txt"
FAKE_GH_REPO=Acme/App attach "$work/desktop.png" >/dev/null 2>&1
check "attach finds the remote when gh names the repo in another case" "0|yes" \
  "$?|$(grep -qF "![desktop.png](https://github.com/Acme/App/raw/$(remote_ref)/desktop.png)" "$work/gh/body.txt" && echo yes || echo no)"
FAKE_GH_REPO=Acme/App check_at "$sha_a"
check "and check passes it, listing the files under gh's name" "0|https://github.com/Acme/App/raw/$(remote_ref)/desktop.png" "$status|$out"

# Errors are exit 2, never 1, each with its reason on stderr.
fresh "$sha_a" "$work/desktop.png"
FAKE_GH_FAIL="json body" check_at "$sha_a"
check "check exits 2 when gh cannot read the body" "2|yes" "$status|$(grep -qF "body of PR 5" <<<"$err" && echo yes || echo no)"
FAKE_GH_FAIL="repo view" check_at "$sha_a"
check "check exits 2 when gh cannot name the repo" "2|yes" "$status|$(grep -qF "name the repo" <<<"$err" && echo yes || echo no)"
FAKE_GH_EMPTY_REPO=1 check_at "$sha_a"
check "check exits 2 when gh names no repo, and says so" "2|yes" \
  "$status|$(grep -qF "could not name the repo" <<<"$err" && echo yes || echo no)"
check_from "$work/stray" "$sha_a"
check "check exits 2 from a checkout with no remote for the PR's repo" "2|yes" "$status|$(grep -qF "acme/app" <<<"$err" && echo yes || echo no)"
GIT_CONFIG_GLOBAL="$work/gitconfig-lost" check_at "$sha_a"
check "check exits 2 when it cannot reach the PR's repo" "2|yes" "$status|$(grep -qF "reach" <<<"$err" && echo yes || echo no)"

for bad in "start with no end" "two sections" "end before start"; do
  case "$bad" in
    "start with no end") printf 'Fixes it.\n<!-- pr-media:start -->\nHead: %s\n\nCloses #4\n' "$sha_a" ;;
    "two sections") printf '<!-- pr-media:start -->\nHead: %s\n<!-- pr-media:end -->\n<!-- pr-media:start -->\nb\n<!-- pr-media:end -->\n' "$sha_a" ;;
    "end before start") printf 'Fixes it.\n<!-- pr-media:end -->\nHead: %s\n<!-- pr-media:start -->\nCloses #4\n' "$sha_a" ;;
  esac > "$work/gh/body.txt"
  check_at "$sha_a"
  check "check exits 2 on a body with $bad" "2|yes" "$status|$(grep -qF "markers" <<<"$err" && echo yes || echo no)"
done

for bad in "no sha" "a short sha" "an upper-case sha"; do
  case "$bad" in
    "no sha") set -- ;;
    "a short sha") set -- aaaaaaa ;;
    "an upper-case sha") set -- AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA ;;
  esac
  check_at "$@"
  check "check exits 2 on $bad and prints the usage" "2|yes" "$status|$(grep -qF "check <pr> <sha>" <<<"$err" && echo yes || echo no)"
done

"$media" bogus >/dev/null 2>&1
check "an unknown command exits 2" "2" "$?"

echo "$passes passed, $failures failed"
[ "$failures" -eq 0 ]
