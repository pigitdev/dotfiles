---
name: match-commit-style
description: Write a commit message in the voice the repository already uses. Use when asked to commit, or to write or improve a commit message.
---

Before writing a commit message, read how this repository writes them:

```sh
git log -15 --format='%s%n%b%n---'
```

Then write the message the same way:

- The subject in the same form as the recent ones: their tense, their
  length, a prefix such as `fix:` only if they use one.
- A body only if recent commits have one, explaining what changed and why,
  in the same plain voice.
- No trailers the recent commits do not have.

If the log is empty, write a one-line subject in the imperative, under 72
characters.
