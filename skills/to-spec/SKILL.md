---
name: to-spec
description: "Turn the current conversation into a spec and publish it to the project issue tracker: no interview, just synthesis of what you've already discussed."
disable-model-invocation: true
---

This skill takes the current conversation context and codebase understanding and produces a spec. Do NOT interview the user; just synthesize what you already know.

Read `docs/agents/issue-tracker.md`, `docs/agents/labels.md` and `docs/agents/conventions.md` first. If they don't exist, tell the user to run `/setup-workflow`.

## Process

1. Explore the repo to understand the current state of the codebase, if you haven't already. Use the project's domain glossary vocabulary throughout the spec, and respect any ADRs in the area you're touching.

2. Sketch out the testing seams at which you're going to test the feature. A testing seam is the seam a test goes through, and a seam is the location where a module's interface lives. Choose them by the seam rule:

**The seam rule.** Each behaviour gets its tests at one testing seam: the highest one where a test can observe the behaviour and still run fast and deterministically. A lower seam gets tests only as a seam exception, for cases the higher seam can't reach at a reasonable cost, such as a large set of input combinations or an error path that is hard to trigger from above.

The rule keeps the number of testing seams across the codebase low, and the ideal number is one. Where you find the testing seams depends on what the repo holds:

- **A testing seams file**, `TESTING-SEAMS.md` at the repo's root. Read it in place of searching the tests. For each behaviour the spec touches, pick the listed testing seam that can observe it. Where no listed testing seam can, propose a new one, mark it as new to the repo, and write its new seam entry.
- **No testing seams file and no tests.** Every testing seam you propose is new to the repo, and each gets a new seam entry.
- **Tests and no testing seams file.** First offer the user the seam survey, which writes the repo's first testing seams file from the tests it has. If the user takes it, stop and tell them to run `/improve-codebase-architecture` and ask for a seam survey, then to rerun `/to-spec` once that file is merged. Otherwise, for each behaviour the spec touches, search the repo's existing tests for where that behaviour is tested today, and prefer the testing seam those tests go through. Propose a new testing seam only where no existing seam can observe the behaviour, and mark it as new to the repo.

For each testing seam, find its seam builder: the one its seam entry names, or else the shared setup the tests at that seam already use. When the seam has none, the work creates one.

A **new seam entry** is the exact text that will land in the testing seams file: a `##` heading and all six fields, in the form the file's `## Format` section gives. In a repo with no file, take the form from `testing-seams-format.md` in the `hooks/` folder of the `setup-workflow` skill. Name the seam builder the work will create. A seam exception gets a new seam entry like any other, and its Covers field states the narrow reason it earns tests of its own. When the repo has no file yet, or the new seam's test files match no listed pattern, put the test file patterns line above the seam entry, as the file will read with it.

A **changed seam entry** is the exact text that will replace a listed seam entry. Propose one for a listed testing seam when the work plans a seam builder its seam entry doesn't name, or when the work shows its Covers or Misses field to be wrong. It copies the listed seam entry's `##` heading, Module, Interface and Path word for word, and changes only Covers, Misses and Seam builder. A change to any other field is a seam retirement plus a new seam entry, as `SEAM-RETIREMENT.md` in the `improve-codebase-architecture` skill describes. Write at most one changed seam entry for each listed seam entry, holding every field the spec changes, and none for a testing seam the spec retires.

When the work's test files at a listed testing seam match no listed pattern, the test file patterns line changes too. Put the new line above the new seam entry or changed seam entry its tests need, or, when no seam entry changes with it, give it alone as a **changed test file patterns line**.

Show the user every proposed testing seam, each with a one-line note on what a test there catches and what it misses, every seam exception with its reason, and every new seam entry in full. Show each changed seam entry and the listed seam entry it replaces in full, side by side, and name the fields that differ. For any change to the test file patterns line, show the old line and the new one, and name each pattern the new line removes, since files matching only that pattern stop counting as test files. Wait for the user to confirm them before you write the spec. The confirmed testing seams fill the seams list in the template's Testing Decisions section, and each confirmed new seam entry, changed seam entry and changed test file patterns line goes into its item word for word.

3. Call the Skill tool with `unslop`, write the spec using the template below, and apply its rules to every section before publishing. A spec is read by humans for months; the template's headings are a fixed format and stay as they are. Then publish it to the project issue tracker. Label it as a spec that is ready to implement (`docs/agents/labels.md` gives the strings), and remove the planning label if you are rewriting an issue that carried one. No further planning pass is needed.

4. Put planning's glossary and ADR changes on the branch the implementation will start from. Run `git status`. When a glossary or ADR file is changed or new, name that branch as `docs/agents/conventions.md` requires, with the spec's number. On the default branch, create the branch and switch to it. Commit those files alone, then push the commit under that name from whichever branch you are on:

   ```sh
   git push origin HEAD:refs/heads/<type>/<issue>-<slug>
   ```

   Running this skill is the user asking for this commit and this push. `/implement` and `/implement-spec` look for the branch by the spec's number and start from it, which is how the glossary and ADRs reach every implementer. The step is done when `git status` shows no glossary or ADR change and the remote has the branch. Name the branch in your closing message. When `git status` shows no such change, there is nothing to push.

5. Recommend what to do next, in the terms below. This is the last thing you say, and you always say it.

<spec-template>

## Problem Statement

The problem that the user is facing, from the user's perspective.

## Solution

The solution to the problem, from the user's perspective.

## User Stories

A LONG, numbered list of user stories. Each user story should be in the format of:

1. As an <actor>, I want a <feature>, so that <benefit>

<user-story-example>
1. As a mobile bank customer, I want to see balance on my accounts, so that I can make better informed decisions about my spending
</user-story-example>

This list of user stories should be extremely extensive and cover all aspects of the feature.

## Implementation Decisions

A list of implementation decisions that were made. This can include:

- The modules that will be built/modified
- The interfaces of those modules that will be modified
- Technical clarifications from the developer
- Architectural decisions
- Schema changes
- API contracts
- Specific interactions

Do NOT include specific file paths or code snippets. They may end up being outdated very quickly.

Exception: if a prototype produced a snippet that encodes a decision more precisely than prose can (state machine, reducer, schema, type shape), inline it within the relevant decision and note briefly that it came from a prototype. Trim to the decision-rich parts, not a working demo, just the important bits.

## Testing Decisions

A list of testing decisions that were made. Include:

- The seams list. Every spec has one, in the form below.
- A description of what makes a good test (only test external behavior, not implementation details)
- Prior art for the tests (i.e. similar types of tests in the codebase)

The seams list opens with `**Seams.**` and holds one item per behaviour or group of behaviours, at the testing seam the user confirmed for it. Each item takes this form, with every field on its own line:

```
- Behaviour: <the behaviour or group of behaviours tested here>
  - Testing seam: <module>, through <its interface>
  - New to the repo: yes | no
  - Catches: <what a test here catches>. Misses: <what it misses>.
  - Seam builder: <the shared setup the tests at this seam already use> | created by this work
  - Seam exception: <why the seam above can't reach these cases at a reasonable cost>
  - New seam entry for TESTING-SEAMS.md: <the new seam entry, in a fenced block on the lines below>
  - Changed seam entry for TESTING-SEAMS.md: <the changed seam entry, in a fenced block on the lines below>
  - Changed test file patterns line for TESTING-SEAMS.md: <the new test file patterns line, in a fenced block on the lines below>
```

For a listed testing seam, `Testing seam` copies the module and the interface from its seam entry. `Seam builder` copies the seam entry's seam builder, or the changed seam entry's when the item has one. `Seam builder` reads `created by this work` when the seam has no shared setup yet. Only a seam exception has the `Seam exception` line. It is an item like any other, at the lower seam, holding the cases its reason covers.

Only an item whose testing seam is new to the repo has the `New seam entry for TESTING-SEAMS.md:` line. It has the line whenever the repo has a testing seams file or has no tests. The exception is a spec from a seam survey, where every item has the line, since the survey writes the repo's first testing seams file. The fenced block holds the new seam entry the user confirmed, unchanged. The test file patterns line sits above the new seam entry when step 2 calls for one.

Only an item whose testing seam is listed can have the `Changed seam entry for TESTING-SEAMS.md:` line. It has the line only when the user confirmed a changed seam entry for it. Its fenced block holds that changed seam entry, unchanged. A changed test file patterns line sits above the changed seam entry when the line changes with it.

The `Changed test file patterns line for TESTING-SEAMS.md:` line holds a test file patterns line that changes alone. It goes on the item whose tests the change concerns. A seam entry's path, in a new seam entry or a changed seam entry, is the one file path a spec gives.

<seams-list-example>
**Seams.**

- Behaviour: a transfer moves money between two of the customer's accounts
  - Testing seam: the ledger module, through `transfer`
  - New to the repo: no
  - Catches: a wrong balance on either account, and a transfer that overdraws. Misses: how the app shows the result.
  - Seam builder: the ledger's test accounts builder
- Behaviour: interest rounding for every currency and balance band
  - Testing seam: the ledger module, through `roundInterest`
  - New to the repo: yes
  - Catches: a rounding error in any one combination. Misses: whether `transfer` applies the rounded amount.
  - Seam builder: created by this work
  - Seam exception: covering every combination through `transfer` takes one account setup per combination.
  - New seam entry for TESTING-SEAMS.md:

    ```
    ## Interest rounding

    - Module: the ledger's interest rounding.
    - Interface: `roundInterest`, called with a currency, a balance and a rate.
    - Path: `test/ledger/rounding/`
    - Covers: the rounded interest for every currency and balance band, since reaching each combination through `transfer` takes one account setup per combination.
    - Misses: whether `transfer` applies the rounded amount.
    - Seam builder: the rounding cases table in `test/ledger/rounding/`, one row per currency and balance band.
    ```
</seams-list-example>

When nothing in the spec has a behaviour to test, the seams list says so in one item, so that having no testing seams is a stated decision:

```
**Seams.**

- None: <why nothing in this spec has a behaviour to test>
```

## Out of Scope

A description of the things that are out of scope for this spec.

## Further Notes

Any further notes about the feature.

</spec-template>

## Recommend tickets, or implementing as-is

A spec is not automatically a pile of tickets. Say which way to go and why, in three or four lines, then let the user decide.

Recommend **`/to-tickets`** when any of these is true:

- the work won't fit in one fresh context window;
- it crosses more than one agreed testing seam, or more than one module's interface;
- it contains a **wide refactor**: one mechanical change whose blast radius fans across the codebase, so no single slice can land green;
- part of it is independently demoable and you'd want it merged before the rest is written;
- parts of it can be built concurrently without touching the same files.

Recommend **`/implement`** (the spec as it stands) when none of them is:

- one testing seam, one module, a handful of vertical slices;
- nothing in it is worth a separate PR.

Don't hedge. Pick one, name the reason that decided it, and name the runner-up only if it was close. If you recommend tickets, say roughly how many you expect and what the first one would be.

---

Adapted from `to-spec` in [mattpocock/skills](https://github.com/mattpocock/skills), by Matt Pocock, MIT. See [LICENSE](./LICENSE).
