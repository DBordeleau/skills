# A changed seam entry may change only what a seam entry says about its testing seam

A listed seam entry can go out of date while its testing seam stays right. Its Covers or Misses field can turn out wrong, or a spec can plan a seam builder that the seam entry doesn't name. ADR 0013 covers adding a seam entry and ADR 0014 covers a seam retirement. Neither covers this case.

We decided that a spec or a fix spec the user approved can give a changed seam entry, which replaces the listed seam entry in place. A changed seam entry keeps the seam entry's heading, Module, Interface and Path, and changes only Covers, Misses and Seam builder. It goes under its own marker, `Changed seam entry for TESTING-SEAMS.md:`, and a new seam entry goes under `New seam entry for TESTING-SEAMS.md:`. code-review rejects a new seam entry whose heading the file already lists, and a changed seam entry whose heading the file doesn't list. The test file patterns line changes by the same route, either above a seam entry or alone. Before approving, the user sees the old and new text side by side.

## Considered options

- Every change as a seam retirement followed by a new seam entry. We rejected it because a seam retirement moves tests or deletes them after a break check. Correcting a Covers field shouldn't touch tests that are fine.
- A changed seam entry that may change any field. We rejected it because Path decides where the pre-push hook lets a test file sit, and Module and Interface decide what the tests go through. Changing one of them in place leaves the existing tests under no listed path, or at a seam the seam entry no longer names. Moving those tests is what a seam retirement is for.
- A block that replaces a listed seam entry whenever its heading matches, with no marker of its own. The implementer instructions worked this way after #31. We rejected it because a new seam entry that reuses a listed heading by accident would overwrite that seam entry, and nothing would flag it.
