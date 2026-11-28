# Seam survey

A **seam survey** gives a repo that already has tests its first testing seams file. It inventories every place the tests go through today, proposes one testing seam for each module, and asks the user to confirm them a module at a time. It publishes the result as a spec, and `/to-tickets` breaks that spec down. Only the testing seams the user confirms reach the file.

The survey reads the repo and changes nothing in it. Its two outputs are the report in the OS temp directory and the spec on the issue tracker. Every test keeps running where it is until a seam retirement the user picked moves or deletes it.

When `TESTING-SEAMS.md` already exists at the repo's root, the repo has its first file. Say so and stop. A change to a listed seam entry's Covers, Misses or Seam builder goes through `/to-spec`, as a changed seam entry. A change to its Module, Interface or Path needs a seam retirement, as [SEAM-RETIREMENT.md](SEAM-RETIREMENT.md) describes, plus a new seam entry.

## 1. Inventory

Read `GLOSSARY.md`, the ADRs, `docs/agents/issue-tracker.md`, `docs/agents/labels.md` and `docs/agents/conventions.md`. Call the Skill tool with "tdd" for the seam rule, and read `testing-seams-format.md` in the `hooks/` folder of the `setup-workflow` skill for the seam entry form.

Then spawn a sub-agent with a fresh context window to read the tests. Give it a notes path outside the repo, and ask for these, in glossary terms:

- The repo's test file patterns, matched against a file's name.
- Every testing seam the tests go through today: the module, the interface the test calls, the directories its test files sit in, the number of test files and the number of test cases, and its seam builder, or none.
- The seams grouped by module.
- Each behaviour tested at two testing seams, with the test at each.
- Each piece of setup copied across test files, in the sense of the "Copied setup" check in the `code-review` skill, with the files that hold a copy.

The inventory is done when every test file in the repo sits under exactly one testing seam, and the test case counts add up to the repo's total.

## 2. Proposal

For each module, propose one testing seam by the seam rule in `tdd`. Sort each other seam of that module into one of two fates:

- **Seam exception.** It keeps tests of its own, for cases the proposed testing seam can't reach at a reasonable cost. State that reason.
- **Seam retirement.** Its tests move to the proposed testing seam, or are deleted after a break check, by [SEAM-RETIREMENT.md](SEAM-RETIREMENT.md). Name the surviving testing seam.

Draft a new seam entry for the proposed testing seam and for each seam exception, in the seam entry form: a `##` heading and all six fields. The Path is the directory the seam's tests already sit under. The seam builder is the one the inventory found, or the one a setup move would create. A seam exception's Covers field states its narrow reason. Put the test file patterns line above the first seam entry.

Give every proposal a recommendation strength: `Strong`, `Worth exploring` or `Speculative`.

This step is done when every module has one proposed testing seam with a recommendation strength, every other seam the inventory found has a fate, and the proposed testing seam and each seam exception have a draft seam entry.

## 3. Report

Write the report in the deepening review's report form: a self-contained HTML file at `<tmpdir>/seam-survey-<timestamp>.html`, opened for the user, with its absolute path given. Take the scaffold, header, style and tone from [HTML-REPORT.md](HTML-REPORT.md). In place of the candidate cards, the report has these sections:

- **Inventory.** One table per module: each testing seam, its interface, its directories, its test file and test case counts, and its seam builder.
- **Module cards.** One `<article>` per module. Its title names the module. Its badge row holds the recommendation strength. It shows a diagram of the module's testing seams sized by test case count, with the proposed testing seam drawn as the deep module and each seam marked for retirement in red. Below the diagram come the proposed testing seam with its draft seam entry, then each other seam with its fate: a seam exception with its reason, or a seam retirement with its surviving testing seam.
- **Cleanup.** Three lists. The tests at seams marked for retirement, by seam. The behaviours tested at two testing seams, with both tests. The setup copied across files, with the files and the seam builder it would move into.
- **Top recommendation.** The seam retirement or setup move you would pick first, and why.

This step is done when the report is open for the user with its absolute path given, it has a module card for every module, and every seam marked for retirement, behaviour tested at two seams and piece of copied setup from the inventory appears in a cleanup list.

## 4. Confirmation

Ask the user about one module per question. Each question gives your recommendation: the proposed testing seam, its draft seam entry, and each other seam's fate. The user confirms it, changes it, or leaves the module out of the file. A module left out gets no seam entry, and its tests stay where they are.

Then ask which seam retirements and which setup moves the user picks from the cleanup lists. Each one the user picks goes in the spec, and each one the user doesn't pick stays where it is.

This step is done when every module has an answer, and every seam retirement and setup move is picked or left.

## 5. The spec

Call the Skill tool with `unslop`. Write the spec in the template of the `to-spec` skill, apply the unslop rules to every section, and publish it to the issue tracker with the labels `to-spec` gives a spec that is ready to implement.

- **The seams list** holds one item per confirmed testing seam and seam exception. Its behaviour is the module's behaviours, or the cases a seam exception's reason covers. It reads `New to the repo: no`, since the seam's tests exist, and ends with the confirmed seam entry under `New seam entry for TESTING-SEAMS.md:`, unchanged. The first item's block opens with the test file patterns line.
- **Implementation Decisions** name each picked seam retirement, with its retired and surviving testing seams, and each picked setup move, with the copied setup and the seam builder it moves into, named in glossary terms. They state that the first ticket adds the testing seams file with every confirmed seam entry and writes no test. The only file paths the spec gives are its seam entries' paths.
- **Out of Scope** names each seam retirement and setup move the user left, and the modules left out of the file.

Then recommend `/to-tickets` on the spec: one ticket that adds the testing seams file, then one ticket per seam retirement and one per setup move.
