---
name: delete-comment
description: Delete code comments — categorize every comment (tautology / stale / excuse / decision record), strip the dead ones, move decisions into ADRs, file issues for hacks, and shrink the comment baseline. Use when the user says "delete comments", "comment cleanup", "/delete-comment", or when CommentPolicyTests fails.
---

# Delete Comments

Comments are banned (docs/adr/0008-comments-are-banned.md). The ratchet —
`NextStepTests/Conventions/CommentBaseline.txt` — pins the remaining debt so it can shrink but never
grow. This skill is the only sanctioned way to shrink it. `scripts/comments` is the tool;
`scripts/ios` runs the enforcement test.

## 1. Inventory

`scripts/comments scan` lists every prose comment line as `path:line:kind` (string literals with
`//` inside and `// MARK:` lines are already excluded — MARK is navigation, not prose).

## 2. Categorize every comment

Read the file around each hit; four buckets, one action each:

- **Tautology** — says only what adjacent names, types, signatures, or tests already say.
  Expected values belong in test assertions. → delete.
- **Stale** — references code, tickets, or behavior that no longer holds. Includes pointers to an
  ADR or design doc that already records the decision — verify the doc covers it, cite it. → delete;
  the information already lives in its home.
- **Excuse** — rationalizes a hacky implementation ("data set is small", "nothing asserts this").
  → delete, then file a GitHub issue for the hack itself (docs/agents/issue-tracker.md): the hack,
  why it is hacky, the proper fix, and where the excusing comment lived. Label it `ready-for-agent`
  or `ready-for-human`.
- **Decision Record** — a non-obvious decision, constraint, contract, or workaround rationale the
  code cannot express. → record it first, then delete: prefer an existing ADR or
  `docs/design/*.md`; otherwise write a new ADR in the house style (title, context,
  Considered Options, Consequences) or extend the doc the comment already points at.

The bar for Decision Record is high: a competent Swift reader must be unable to reconstruct it
from the file. Anything below the bar is a Tautology.

## 3. Strip

- Whole tree clean: `scripts/comments strip`.
- Some comments deferred (e.g. a Decision Record whose ADR needs more investigation than this pass
  affords): write their `path:line` entries — from the scan output — to a file, then
  `scripts/comments strip --keep that-file`.
- Verify with `git diff`: nothing but comment lines may change. `scripts/comments scan` again —
  what remains is exactly the deferred set.

## 4. Shrink the baseline

`scripts/comments baseline > NextStepTests/Conventions/CommentBaseline.txt` — commit sources and
baseline together. Counts may only decrease; a file absent from the baseline has an allowance of
zero, so new files arrive comment-free.

## 5. Enforce

`scripts/ios test -only-testing:NextStepTests/CommentPolicyTests` must pass. It counts
with the same scanner and fails the build on any comment above allowance, listing the offending
files. `scripts/comments check` prints baseline vs current without booting a simulator.

## Done when

The baseline reaches zero and stays there: from then on any new comment fails the build the day it
appears, and this skill is the process for re-homing whatever rare decision someone tried to hide
in a comment instead of an ADR.
