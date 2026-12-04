# Testing seams

The testing seams this repo has agreed to. Read this file before you plan or write a test.

- A test file goes only under a path a seam entry below lists. The pre-push hook rejects a push that adds a test file anywhere else. When no listed testing seam can observe a behaviour, stop and report it.
- A seam entry is added only when a ticket or fix spec carries it, in the same change as the first tests under its path.

## Format

The test file patterns line comes once, before the first seam entry. It starts with `Test file patterns:` and gives each pattern in backticks, separated by spaces, as in ``Test file patterns: `*.test.ts` `test_*.py` ``. A repo lists one pattern for each kind of test file it has. A pattern is a shell glob matched against a file's name, not its path.

Each seam entry opens with a `##` heading and has six fields. Each field is a bullet that starts with the field's name and a colon, in this order:

1. Module: the module, in glossary terms.
2. Interface: the interface a test calls.
3. Path: the directory its test files live under, in backticks, relative to the repo root and ending in `/`, as in ``- Path: `tests/` ``.
4. Covers: what a test there covers.
5. Misses: what a test there misses.
6. Seam builder: the shared setup its tests use.

The hook reads the test file patterns line and the path lines, so those keep the exact form above. The other fields are prose. A malformed line of either kind makes the hook reject every push until someone fixes it.

A seam exception is a seam entry like any other. Its Covers field states the narrow reason it earns tests of its own.

The file lists testing seams only. Individual behaviours and tests belong in the tests.

Test file patterns: `*.test.sh`

## The pre-push hook

- Module: the pre-push hook.
- Interface: the hook run as a command inside a throwaway git repo, with ref lines on standard input, as git runs it.
- Path: `tests/`
- Covers: which pushes pass and which are rejected, and the wording of each message.
- Misses: whether git finds the hook on a real push, and whether a checkout with CRLF line endings breaks it. The two hand dry-run pushes in the environment doc cover those.
- Seam builder: a function that makes a throwaway repo with a given testing seams file and a given set of commits.

## The setup-workflow re-run commands

- Module: the re-run of setup-workflow on a repo that is already set up.
- Interface: the commands in `skills/setup-workflow/SKILL.md`'s "Re-running on a repo that is already set up" section, read out of the file and run in a POSIX shell against a throwaway skills clone and a throwaway set-up repo.
- Path: `tests/`
- Covers: whether the fragment merge and the hook merge run as written, from the working directory the section implies, and leave the repo's copy merged with no stray files in the repo, and no temporary file left in the temp directory once the section's own cleanup has run.
- Misses: the prose around the commands, the PowerShell variants, and any command not written in backticks.
- Seam builder: a function that makes a throwaway skills clone with a fragment and a hook at two commits, and a throwaway set-up repo whose copies carry local edits, with TMPDIR pinned to an empty directory so a test can list every temporary file the commands leave.
