---
name: to-tickets
description: Break a plan, spec, or the current conversation into a set of tracer-bullet tickets, each declaring its blocking edges, published to the configured tracker (edges as text in one file per ticket locally, or native blocking links on a real tracker).
disable-model-invocation: true
---

# To Tickets

Break a plan, spec, or conversation into a set of **tickets**: tracer-bullet vertical slices, each declaring the tickets that **block** it.

Read `docs/agents/issue-tracker.md`, `docs/agents/labels.md` and `docs/agents/conventions.md` first. If they don't exist, tell the user to run `/setup-workflow`.

## Process

### 1. Gather context

Work from whatever is already in the conversation context. If the user passes a reference (a spec path, an issue number or URL) as an argument, fetch it and read its full body and comments.

### 2. Explore the codebase (optional)

If you have not already explored the codebase, do so to understand the current state of the code. Ticket titles and descriptions should use the project's domain glossary vocabulary, and respect ADRs in the area you're touching.

Look for opportunities to prefactor the code to make the implementation easier. "Make the change easy, then make the easy change."

### 3. Draft vertical slices

Break the work into **tracer bullet** tickets.

<vertical-slice-rules>

- Each slice cuts a narrow but COMPLETE path through every layer (schema, API, UI, tests): vertical, NOT a horizontal slice of one layer
- A completed slice is demoable or verifiable on its own
- Each slice is sized to fit in a single fresh context window
- Any prefactoring should be done first

</vertical-slice-rules>

Give each ticket its **blocking edges**: the other tickets that must complete before it can start. A ticket with no blockers can start immediately.

**Wide refactors are the exception to vertical slicing.** A **wide refactor** is one mechanical change (rename a column, retype a shared symbol) whose **blast radius** fans across the whole codebase, so a single edit breaks thousands of call sites at once and no vertical slice can land green. Don't force it into a tracer bullet; sequence it as **expand–contract**. First expand: add the new form beside the old so nothing breaks. Then migrate the call sites over in batches sized by blast radius (per package, per directory), each batch its own ticket blocked by the expand, keeping CI green batch to batch because the old form still exists. Finally contract: delete the old form once no caller remains, in a ticket blocked by every migrate batch. When even the batches can't stay green alone, keep the sequence but let them share an integration branch that all block a final integrate-and-verify ticket; green is promised only there.

Give each ticket its **testing line**: the testing seam and the seam builder for its slice, copied from the spec's seams list. Copy it and choose nothing. The user confirmed those testing seams when the spec was written, and a ticket that names another seam disagrees with its spec.

- Find each seams-list item whose behaviour the ticket's slice builds, and write one testing line per item, in the form the templates below give. Copy the item's testing seam and seam builder as the spec words them, and its seam exception reason when it has one.
- A seams-list item whose testing seam is new to the repo can end with the line `New seam entry for TESTING-SEAMS.md:` and a fenced block holding the new seam entry, with all six fields and sometimes the test file patterns line above them. That new seam entry is the only way the testing seam reaches the testing seams file. Block every other ticket that writes tests under its path on the ticket that carries it, since the pre-push hook rejects those tests until the seam entry is in the file.
- A seams-list item whose testing seam is listed can end with the line `Changed seam entry for TESTING-SEAMS.md:` and a fenced block holding the changed seam entry. Any item can end with the line `Changed test file patterns line for TESTING-SEAMS.md:` and a fenced block holding the changed test file patterns line.
- **Placement.** One ticket carries each new seam entry, changed seam entry and changed test file patterns line, chosen in dependency order:
  - a new seam entry goes to the ticket that builds the module, the first whose slice writes tests under the seam entry's path, or to the first ticket when tests under that path already exist;
  - a changed seam entry goes to the ticket that builds the seam builder it names, or else the first ticket that adds tests at its testing seam, or else the first ticket;
  - a changed test file patterns line goes to the first ticket that writes a test file the new line is needed for, or else the first ticket.

  Copy each fenced block into its ticket word for word, where the templates below show. Copy only the new seam entries, changed seam entries and changed test file patterns lines the spec gives, and write none of your own.
- A fix spec has no seams list. Its tickets copy the testing seam and the seam builder from its `## Regression test`. When that section ends with a new seam entry, a changed seam entry or a changed test file patterns line, the ticket that writes the regression test carries it, in place of the placement rule above.
- A seam retirement the spec names is one ticket, at effort `high`. Its testing line takes the seam retirement form below, and its body carries the `## Seam retirement` section that `## The ticket` in the `improve-codebase-architecture` skill's `SEAM-RETIREMENT.md` describes. Write one only for a seam retirement the spec names.
- A spec from a seam survey has its first ticket add the testing seams file. That ticket carries every seam entry in the seams list, writes no test, and blocks every other ticket. Each setup move the spec names, moving copied setup into a seam builder, is one ticket, and its testing line names the testing seam that seam builder serves. Write one only for a setup move the spec names.
- A ticket with no behaviour to test, such as a copy change, says so on its testing line.
- When the spec has no seams list, or the slice builds a behaviour that no item covers, there is nothing to copy. Before you present the breakdown, agree the missing testing seams with the user once, by step 2 of `## Process` in the `to-spec` skill. Post the confirmed testing seams as a comment on the spec, written as a seams list in the form the `to-spec` template gives and with each confirmed new seam entry, changed seam entry and changed test file patterns line in full, so that `code-review` has them in writing. The testing lines and carried blocks copy from that comment.

### 4. Quiz the user

Present the proposed breakdown as a numbered list. For each ticket, show:

- **Title**: short descriptive name
- **Effort**: `medium` or `high`, by the rule in `docs/agents/conventions.md`
- **Testing seam**: each testing seam and seam builder from the ticket's testing line, or that it has no behaviour to test
- **New seam entry**: the `##` heading and path of each new seam entry the ticket carries, or none
- **Changed seam entry**: the `##` heading and changed fields of each changed seam entry the ticket carries, or none
- **Changed test file patterns line**: the changed test file patterns line the ticket carries, or none
- **Blocked by**: which other tickets (if any) must complete first
- **What it delivers**: the end-to-end behaviour this ticket makes work

Ask the user:

- Does the granularity feel right? (too coarse / too fine)
- Does each ticket carry the testing seam its slice is tested at?
- Does each new seam entry sit in the ticket that step 3's placement rule gives it?
- Does each changed seam entry sit in the ticket that step 3's placement rule gives it?
- Does each changed test file patterns line sit in the ticket that step 3's placement rule gives it?
- Are the blocking edges correct: does each ticket only depend on tickets that genuinely gate it?
- Should any tickets be merged or split further?

Iterate until the user approves the breakdown.

### 5. Publish the tickets to the configured tracker

Call the Skill tool with `unslop` first, and apply its rules to every ticket title and body. The templates' headings are a fixed format and stay as they are.

Publish the approved tickets. **How** depends on the tracker `/setup-workflow` configured; the tickets are the same either way, only the shape of the blocking edges changes:

- **Local files** → write one file per ticket at `issues/<NN>-<slug>.md` in the feature's `.scratch/<NN>-<feature-slug>/` directory, or for a fix spec in the `.scratch/bugs/<NN>-<slug>/` directory beside it, numbered from `01` in dependency order (blockers first). Each file's "Blocked by" lists the numbers/titles it depends on. Use the per-ticket file template below: one ticket per file, never a single combined file.
- **A real issue tracker (GitHub, Linear, …)** → publish one issue per ticket in dependency order (blockers first) so each ticket's blocking edges can reference real identifiers. Use the platform's native blocking relationship where it has one; otherwise set each ticket's "Blocked by" to the blocking issues. If the source was an existing issue, make each ticket its sub-issue (tracker doc's operation). Label each one a ticket that is ready to implement (`docs/agents/labels.md` gives the strings) unless instructed otherwise; the tickets are agent-grabbable by construction.

Work the **frontier**: any ticket whose blockers are all done. For a purely linear chain that means top to bottom.

Do NOT close or modify any parent issue. The one thing you add to it is the comment from step 3 that records the testing seams agreed for a spec with no seams list.

<local-ticket-template>

# <NN>: <Ticket title>

Effort: <medium|high>

Testing seam: <module>, through <its interface>. Seam builder: <seam builder>.

**What to build:** the end-to-end behaviour this ticket makes work, from the user's perspective, not a layer-by-layer implementation list.

**New seam entry for TESTING-SEAMS.md:**

```
<the fenced block from the spec's seams-list item or the fix spec's `## Regression test`, word for word>
```

**Changed seam entry for TESTING-SEAMS.md:**

```
<the fenced block from the spec's seams-list item or the fix spec's `## Regression test`, word for word>
```

**Changed test file patterns line for TESTING-SEAMS.md:**

```
<the fenced block from the spec's seams-list item or the fix spec's `## Regression test`, word for word>
```

**Blocked by:** the numbers/titles of the tickets that gate this one, or "None (can start immediately)".

**Status:** ready-for-implementation

- [ ] Acceptance criterion 1
- [ ] Acceptance criterion 2

</local-ticket-template>

<issue-template>

Effort: <medium|high>

Testing seam: <module>, through <its interface>. Seam builder: <seam builder>.

## Parent

A reference to the parent issue on the tracker (if the source was an existing issue, otherwise omit this section).

## What to build

The end-to-end behaviour this ticket makes work, from the user's perspective, not layer-by-layer implementation.

## New seam entry for TESTING-SEAMS.md

```
<the fenced block from the spec's seams-list item or the fix spec's `## Regression test`, word for word>
```

## Changed seam entry for TESTING-SEAMS.md

```
<the fenced block from the spec's seams-list item or the fix spec's `## Regression test`, word for word>
```

## Changed test file patterns line for TESTING-SEAMS.md

```
<the fenced block from the spec's seams-list item or the fix spec's `## Regression test`, word for word>
```

## Acceptance criteria

- [ ] Criterion 1
- [ ] Criterion 2

## Blocked by

- A reference to each blocking ticket, or "None (can start immediately)". Omit this section when blockers were set as native edges.

</issue-template>

The testing line sits below the effort line in both templates, one line per seams-list item the slice builds. `Seam builder` reads `created by this work` when the spec's item does. An item that is a seam exception ends its line with the reason:

```
Testing seam: <module>, through <its interface>. Seam builder: <seam builder>. Seam exception: <reason>.
```

A seam retirement ticket's testing line names the surviving testing seam and ends with the retired one:

```
Testing seam: <surviving module>, through <its interface>. Seam builder: <seam builder>. Retires: <retired module>, through <its interface>.
```

A ticket with no behaviour to test has one testing line:

```
Testing seam: none. <why this ticket has no behaviour to test>.
```

A ticket has the `New seam entry for TESTING-SEAMS.md` part only when it carries a new seam entry, with one fenced block per new seam entry. It has the `Changed seam entry for TESTING-SEAMS.md` part only when it carries a changed seam entry, with one fenced block per changed seam entry. It has the `Changed test file patterns line for TESTING-SEAMS.md` part only when it carries a changed test file patterns line, in one fenced block. A ticket leaves out each part it has nothing for.

In either form, avoid specific file paths or code snippets: they go stale fast. A carried new seam entry, changed seam entry or changed test file patterns line is the first exception: copy it whole, path and all, because it is the exact text that lands in the testing seams file. The second: if a prototype produced a snippet that encodes a decision more precisely than prose can (state machine, reducer, schema, type shape), inline it and note briefly that it came from a prototype. Trim to the decision-rich parts, not a working demo, just the important bits.

---

Adapted from `to-tickets` in [mattpocock/skills](https://github.com/mattpocock/skills), by Matt Pocock, MIT. See [LICENSE](./LICENSE).
