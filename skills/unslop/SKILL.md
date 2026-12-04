---
name: unslop
description: Rewrite an issue or PR body to remove AI tells (filler, stock vocabulary, vague claims, padded lists) before it is posted, keeping its meaning, tone and required lines. Skills that write issue or PR bodies hand their drafts to it. Use when drafting or editing an issue or PR body, or when the user asks to unslop, de-AI or tighten one.
license: MIT
metadata:
  tags: writing issues pull-requests style
---

# Unslop

**Rewrite the draft so it reads like a person who knows the code wrote it.** Scan the draft for the rules below, then rewrite the lines that break one. Keep the meaning and the tone; change nothing that isn't a tell.

Scope: issue and PR bodies (descriptions), not commit messages and not skill prose.

Leave required lines unchanged: an attribution footer such as "🤖 Generated with [Claude Code](https://claude.com/claude-code)", `Closes #n` lines, a template's headings, code, commands, quoted output and links.

Rule numbers are stable ids other skills cite, such as "unslop rule 7". A removed rule leaves a gap; a new rule takes the next number.

## Rules

1. No trailing "-ing" phrase that adds no fact ("ensuring reliability", "highlighting the need").
2. No vague attributions ("experts agree", "it is widely known"). Name the source or delete the claim.
3. Use the plain word: "use", not "leverage" or "utilize". No stock AI vocabulary: additionally, crucial, delve, enhance, foster, landscape, pivotal, robust, seamless, showcase, testament, underscore, vibrant.
4. Say "is" or "has", not "serves as", "stands as", "boasts" or "features".
5. No "not just X, but Y", and no "from X to Y" unless X and Y sit on a real scale. State the point.
6. Don't force ideas into threes. List as many as there are.
7. One name per thing. Repeat it rather than vary it.
8. No bold label that restates its line ("**Performance:** Performance improved"). A bold lead-in that adds new detail is fine.
9. No decorative emoji. Required lines keep theirs.
10. No chatbot openers or closers: no praise or agreement up front, no "I hope this helps" or "Let me know if" at the end.
11. Cut filler: "in order to" becomes "to"; delete "it is important to note that". Cut an adverb or give the number. One hedge at most.
12. Say what it does, not how it feels: name the mechanism, the file or the number. Cut a sentence that could appear unchanged in another project's issue, including a generic conclusion.
13. No metaphor, personified code or abstract metaphor noun (wedge, nexus, north star, flywheel, paradigm) where a literal word exists.
14. One idea per sentence, in active voice, naming the actor unless it is unknown or doesn't matter.
15. Write whole sentences with their articles and verbs. Spell out arrows and abbreviations the reader may not know.
16. No em dashes, en dashes, or hyphens used as dashes: use a period, a comma, a colon or parentheses. Spell ranges out ("S1 to S5").

pstack's rules against parentheses and colons as connectors are left out: toolkit's own prose keeps colons as connectors and uses parentheses freely.

## Credits

Adapted from the `unslop` skill in [pstack](https://github.com/cursor/plugins/tree/main/pstack) (MIT).
