---
name: unslop
description: Rewrite a text to remove the patterns that mark it as AI-written, keeping its meaning, facts and tone. Checks a short numbered list (stock AI words, trailing "-ing" phrases, vague attributions, forced threes, chatbot openers and closers, filler, stacked hedges, dashes, passive voice) and returns the rewritten text. Run by every skill that writes an issue or PR body (collect-feedback, tech-debt, refine-issues, ux-crawl, implement, tackle-issues, review-pr, ship-pr, address-review), before the body is shown or posted. Use when the user asks to unslop, de-AI or tighten a piece of writing.
license: MIT
metadata:
  tags: writing editing issues pull-requests style
---

# Unslop

**Rewrite the text without the patterns below, and keep its meaning.** Facts, links, code, numbers and issue references stay unchanged, and so do quotes, commands, code blocks, template field labels and required lines such as an attribution footer. Match the text's tone. Return the rewritten text only; if no rule fires, return it as it was.

Rule numbers are stable ids that other skills cite. A removed rule leaves a gap; a new rule takes the next number.

1. No trailing "-ing" phrase that adds no fact ("..., highlighting the need for", "..., ensuring reliability").
2. No vague attributions ("experts agree", "it is widely known"). Name the source or delete the claim.
3. No stock AI words: additionally, crucial, delve, enhance, foster, landscape, pivotal, robust, seamless, showcase, testament, underscore, vibrant.
4. Say "is" or "has", not "serves as", "stands as", "boasts" or "features".
5. No "not just X, but Y". State the point.
6. Don't force ideas into threes. List as many as there are.
7. One name per thing. Once something has a name, repeat it; don't swap in synonyms.
8. No "from X to Y" unless X and Y sit on a real scale.
9. No em dashes, en dashes, or hyphens used as dashes. Use a period, a comma or a colon.
10. Bold only what the reader must not miss. No bold label that restates its line ("**Performance:** Performance improved").
11. Sentence case headings.
12. No decorative emoji.
13. Straight quotes.
14. No chatbot openers or closers: no praise or agreement up front, no "I hope this helps" or "Let me know if" at the end.
15. Cut filler. "In order to" becomes "to". Delete "it is important to note that".
16. One hedge at most, and only where the doubt is real.
17. No generic conclusion. End on a specific plan or fact, or just stop.
18. No metaphor, aphorism or personified code where a literal phrase exists. No abstract metaphor nouns: paradigm, north star, flywheel, wedge, nexus, scaffolding, ratchet. Use the concrete word.
19. Say what it does, not how it feels. Name the mechanism or the number: cut adverbs or use a stronger verb, and give the number instead of "significantly". Cut a sentence that could appear unchanged in another project's docs.
20. One idea per sentence. Split a sentence the reader has to reread.
21. Active voice. Name the actor unless it is unknown or doesn't matter.
22. Use the plain word: "use", not "utilize" or "leverage"; "help", not "facilitate".
23. Write prose as whole sentences, with their articles and verbs. Spell out arrows and abbreviations the reader may not know.

Adapted from the `unslop` skill in [pstack](https://github.com/cursor/plugins/tree/main/pstack) (MIT).
