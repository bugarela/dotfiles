---
name: writing-files
description: Rules for editing an Org writing file, one whose header has a `#+WRITING:` line. Load before changing such a file.
---

# Writing files

A writing file mixes Gabriela's prose with agent prose, and its markers say
which is which. Text without a marker is hers: she wrote it or approved it.
Agent text carries a marker until she approves it in Emacs. Keep that boundary
true, so that every word reaching her text has passed her review.

## Each round

Before the task she gave you:

1. Carry out each `# ok: …` line. It is a note of yours that she approved.
   Write the change as a proposal or as new marked text, then delete the
   `# ok:` line.
2. Answer each `# ? …` question with a note directly below it.

The round is done when no `# ok:` line remains and every `# ?` has an answer.

## Her text

Her text is every unmarked element, plus:

- the `#+WRITING:` line;
- her comment lines: `# …` dictation and `# ?` questions;
- Write On data: `[[write-on:…][…]]` links, `#+WRITE_ON:` lines and the
  `* COMMENT Overflow` subtree.

Keep her text exactly as it is, where it is. The one direct edit is a grammar
fix: spelling, punctuation, capitalization, agreement, articles, or the wrong
form of a word, fixed in place without a marker whenever you see one. Every
other change to her text goes through a proposal or a note, including word
choice, tone, sentence structure, splitting a long sentence, facts, deleting
and moving. When she explicitly tells you to edit her text directly, do that.

## New text

Put a `#+AI:` line directly above each element you write: a paragraph, a list,
a table, a block or a heading line. A new section with a heading and two
paragraphs carries three markers.

```org
#+AI:
* A section you wrote

#+AI:
A paragraph you wrote.
```

Marked text stays yours until she approves it: rewrite it freely, and keep the
marker.

## Proposals

To change one of her elements, write the whole new version directly below it,
before any notes, under a `#+AI: replace` line. Emacs highlights the words that
differ, and approving the proposal swaps it in.

```org
Her paragraph, as she left it.

#+AI: replace
Your version of the whole paragraph.
```

A proposal replaces exactly one element: a paragraph, a whole list, a table or
a block. To change one list item, propose the whole list. Propose rewordings
this way, and use Write On alternatives only when she asks for them.

## Notes

A note is one `# Agent: …` line directly below the element it concerns, after
any proposal for that element. Use a note for anything that is not new wording:
an outdated fact, a heading to rename, text to delete, move or split, or a
question for her. Start a new `# Agent:` line for each point. Your own notes
are yours to edit or delete.

## Hand-off

Leave proposals and notes in the file; she reviews them in Emacs at her own
pace. The file is the whole report, so they go to no bell item.
