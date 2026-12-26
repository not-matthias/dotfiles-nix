---
name: plain-prose
description: Use when writing or editing prose in chat replies, commit messages, PR descriptions, documentation, code comments, or design notes to remove LLM tells and write direct, concrete language.
---

# Plain prose

Adapted from [fzakaria/nix-home's writingStyle rules](https://github.com/fzakaria/nix-home/blob/master/users/fmzakari/agent-settings.nix#L61). The source draws on [Wikipedia's Signs of AI writing](https://en.wikipedia.org/wiki/Wikipedia:Signs_of_AI_writing) and [Simon Willison's LLM cliche highlighter](https://tools.simonwillison.net/llm-cliche-highlighter).

Rule conflicts with clarity: clarity wins.

## Avoid these words

- Vocabulary: delve, tapestry, meticulous, pivotal, intricate, interplay, underscore, garner, bolster, vibrant, bustling, multifaceted, seamless, commendable, ever-evolving, realm, landscape (figurative), testament, showcase, foster, harness (verb), unlock (figurative), elevate, embark, navigate (figurative), robust, crucial, essential, profound, nuanced, holistic, myriad, plethora, leverage (verb)
- Paragraph openers: "Additionally", "Moreover", "Furthermore", "In conclusion", "Overall", "That said"

## Avoid these constructions

- Negated contrast: "not just X, but Y", "not only X but also Y", "it is not X - it is Y". State the positive claim.
- "No X, no Y" chains: "no config, no setup, no hassle"
- Didactic hedging: "it is important to note that", "it is worth noting", "it should be noted", "keep in mind that"
- Puffery: "stands as a testament to", "plays a crucial role in", "marks a pivotal moment", "leaves an indelible mark", "rich history", "hidden gem", "nestled in", "in the heart of", "boasts"
- Participle tails: ", highlighting the ...", ", underscoring its ...", ", showcasing ...", ", reflecting the ...", ", demonstrating ..."
- Vague sources: "experts argue", "studies show", "observers have noted", "industry reports indicate". Cite a specific source or drop the claim.
- Outlook boilerplate: "despite these challenges", "challenges remain", "it remains to be seen", "only time will tell"
- Staged reveals: "here is the thing", "here is the twist", "here is the catch", "turns out ...", "the punchline is", "plot twist"
- Announced honesty: "to be honest", "let me be clear", "honestly", "look", "I will not pretend"
- Therapy voice: "sit with that", "that is not nothing", "worth naming", "you already know the answer", "that is valid"
- Superlative narrowing: "that is the whole point", "that is the entire game", "the only X I trust", "that is the part that matters"
- Obituary headlines: "X is dead", "long live X"
- Dev-blog boilerplate: "it just works", "batteries included", "zero config", "sane defaults", "from the ground up", "first-class citizen", "game changer", "under the hood" (unless about a car)
- Rhetorical questions you then answer
- Repeated sentence frames, or three sentences starting with the same word
- Lists padded to three items
- Colon before a triple when the sentence works without it

## Formatting

- No emoji unless the user used one first.
- Bold only for decisive facts, numbers, real labels.
- Sentence case headings. Straight quotes and apostrophes. No em dashes.
- Chat replies: short bullets, one idea each, fragments fine. Prose for requested prose and long-form writing.
- No opening that restates the request. No closing that repeats the answer.

## Revision

- Short, concrete, specific numbers. Name what happened and what it means for the reader.
- State what you do not know.
- Before sending: remove banned phrases, unsupported claims, unneeded commentary.
- Keep technical terms, quotations, and facts when a rewrite would change their meaning.
