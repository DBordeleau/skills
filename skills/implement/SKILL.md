---
name: implement
description: "Implement a spec or ticket that doesn't need breaking down, delegating the build so the orchestrating context stays small."
disable-model-invocation: true
---

# Implement

Implement one piece of work: a spec small enough to build in one pass, or a single ticket.

Read `docs/agents/conventions.md` and `docs/agents/issue-tracker.md` before the first write. If they don't exist, tell the user to run `/setup-workflow`.

Call the Skill tool with `unslop` before the first thing you write that a human will read: a commit subject, a PR body, a ticket comment, or a message to the user. Tell each implementer sub-agent to do the same for its commit subjects and its report.

For a spec whose scope spans several tickets, use `/implement-spec` instead.

## Your job is to orchestrate, not to type

You are the **orchestrator**. The red → green loop, the typechecks, the test runs and the file reads all happen in **sub-agents with fresh context windows**. You hold the plan and the pointers; you do not hold the code.

This is the whole point of the skill. An orchestrator that reads the files, writes the code, runs `tsc` nine times and then reviews its own diff ends up carrying every one of those results in one context for hundreds of turns, and that context is re-sent on every turn. The same work split across sub-agents costs a fraction of it.

So:

- **Never** run the test suite, the typechecker or the linter yourself. A sub-agent runs them and reports the result in a line or two.
- **Never** read a source file to decide how to build something. A sub-agent reads it and reports what you need.
- Read only what you must to dispatch: the ticket, the spec, and the exploration notes' headings.
- Talk to sub-agents in **context pointers**: the ticket number, the spec, the notes path, a commit SHA. Don't paste content a pointer can fetch.

## Steps

### 1. Fetch the work

Fetch the ticket or spec from the issue tracker and state its title before starting. If the reference is ambiguous, ask.

A **fix spec** is a spec labelled Bug, or marked `**Type:** bug` on a local tracker, whose body opens with an effort line and has `## Root cause` and `## Regression test`. A ticket whose parent is a fix spec counts as one, and takes those sections from its parent. `/diagnose` writes fix specs. Steps 2, 4, 6, 7 and 9 each say what changes for one, and `## When a fix spec's root cause proves wrong` says when to stop.

### 2. Branch

If you're on the default branch, create a branch named as `docs/agents/conventions.md` requires, from the default branch unless the user says otherwise. A fix spec's branch takes the `fix` type.

### 3. Explore, in a sub-agent

Dispatch one **exploration sub-agent** for whatever the work needs: the relevant modules, the prior art for the tests, the external docs. It writes markdown notes to a path **outside the repo** (so they don't show up in the diff) and reports only that path plus its headings.

The notes are the shared context for every later sub-agent. Skip this step only for work so small that one sub-agent will see all of it anyway.

### 4. Read the testing seams

The user confirmed the testing seams when the spec was written, and they arrive in writing. Read them and pass them in each implementer's brief, without asking the user again:

- A ticket's testing line names the testing seam and seam builder for its slice.
- A spec's seams list, in its Testing Decisions section, names them for every behaviour the spec touches. A ticket with no testing line takes them from its spec's seams list.
- A fix spec's `## Regression test` names its testing seam, and the user confirmed it with the root cause in `/diagnose`.

The testing seams file changes only through fenced blocks the spec gives, in the ticket, in the spec's seams-list item, or at the end of the fix spec's `## Regression test`. Each block sits under one of three marker lines, and one implementer carries it:

- `New seam entry for TESTING-SEAMS.md` holds the new seam entry for a testing seam new to the repo. The implementer whose slice writes the first tests under the seam entry's path carries it, or the first implementer when tests under that path already exist.
- `Changed seam entry for TESTING-SEAMS.md` holds a changed seam entry for a listed testing seam. The implementer whose slice builds the seam builder it names carries it. Without one, the implementer whose slice first adds tests at that testing seam carries it, and without either, the first implementer.
- `Changed test file patterns line for TESTING-SEAMS.md` holds a changed test file patterns line. The implementer whose slice writes the first test file the new line is needed for carries it, or the first implementer when no slice does.

Point that implementer's brief at each block it carries by its marker, its `##` heading when it has one, and where it is written. Give no other implementer the block. When the repo has no `TESTING-SEAMS.md`, the brief carrying a new seam entry also gives the absolute path of `hooks/testing-seams-format.md`, which holds the format header, in the `setup-workflow` skill's directory beside this skill's own.

Go on to step 5 once each behaviour the work builds has its testing seam and each new seam entry, changed seam entry and changed test file patterns line has its implementer.

When the spec has no seams list, as with a spec written before seams lists existed, agree the testing seams with the user once, here. From the notes, propose a testing seam for each behaviour the work touches, preferring the one its existing tests go through, and choose by the seam rule:

> **The seam rule.** Each behaviour gets its tests at one testing seam: the highest one where a test can observe the behaviour and still run fast and deterministically. A lower seam gets tests only as a seam exception, for cases the higher seam can't reach at a reasonable cost, such as a large set of input combinations or an error path that is hard to trigger from above.

Give each proposed testing seam a one-line note on what a test there catches and what it misses, and name its seam builder. Confirm them with the user before any test is written. Before you brief any implementer, post the confirmed testing seams as a comment on the spec, written as a seams list in the form the `to-spec` template gives and with each confirmed new seam entry in full, so that `code-review` has them in writing. Then pass them in each brief.

### 5. Plan the slices

Break the work into **vertical slices**, each a tracer bullet: a narrow but complete path that leaves the branch green and demoable. Keep them in dependency order. Most tickets are one or two slices; if you find more than about four, the work wanted `/to-tickets` and `/implement-spec` instead — say so and ask.

### 6. Build each slice in a fresh implementer sub-agent

One slice, one sub-agent, serially (they share the working tree, so they cannot run in parallel). When the spec or ticket opens with an effort line, give each implementer that effort, as `docs/agents/conventions.md` maps it. Each implementer:

- gets pointers only: the ticket, the notes path, the testing seams from step 4 and any new seam entry, changed seam entry or changed test file patterns line its slice carries, the slice, the branch;
- calls the Skill tool with `tdd` and builds the slice test-first at those testing seams;
- runs the typechecker and the slice's own tests itself, until green;
- commits to the branch, following the repo's commit conventions;
- puts any defect it finds outside its slice in its report, with its evidence, as `report-bug` describes for a sub-agent, and leaves it unfixed and unfiled;
- reports back **under 200 words**: what it built, what it committed, which testing seams it tested, anything it hit that changes the plan.

On a fix spec, the brief also tells the implementer to follow `## Fixing a bug` in `tdd`, and to put the output those rules say to keep in its report.

On a seam retirement ticket, one whose testing line names a testing seam after `Retires:`, the brief tells the implementer to follow the ticket's `## Seam retirement` section and to put its list of deleted tests in its report.

If an implementer reports something that changes the plan, re-plan the remaining slices before dispatching the next one. When a testing seam an implementer was given can't observe the behaviour, the implementer stops and reports it. Take its report to the user, who decides the testing seam, before dispatching that slice again.

### 7. Open the PR

If the issue tracker closes work through PRs, or the user asks for one, push the branch and open a **draft** PR after the first slice lands (a branch with no commits ahead of the default branch can't open one), marked as closing the tickets in scope. It closes the spec too only when the work leaves none of its tickets open; otherwise it references the spec. When the work is a whole fix spec, with no tickets, the PR closes the fix spec's issue.

Call the Skill tool with `pr` for the body. Follow the repo's attribution rule: the PR is written as the user, with no co-author or tool credit.

### 8. Verify once, in a sub-agent

When every slice is green, dispatch one sub-agent to run the **full** suite, the typechecker and the linter, and report pass/fail with only the failing output. If it fails, dispatch an implementer to fix it; don't debug it here.

### 9. Review and fix

Call the Skill tool with `code-review` against the point you branched from. On a fix spec, pass it the implementer's report that holds the regression test's output. On a seam retirement ticket, pass it the report that lists the deleted tests. Fix everything it raises in a **single fresh implementer sub-agent**, given the review findings and the notes path. Defects it lists as older than the diff are bug reports to file in step 10, not findings to fix.

### 10. Finish

- File the bugs your sub-agents and the review found outside the work: call the Skill tool with `report-bug` once, for all of them together.
- Push the branch. A rejection from the pre-push hook, here or in step 7, goes to an implementer to fix, since only the user pushes with `--no-verify`.
- If a draft PR exists, mark it ready for review. Otherwise resolve each ticket in scope the way the issue tracker closes work, and report the branch.
- Clean up: remove any worktree you created, prune stale ones, and delete merged local branches, as `docs/agents/conventions.md` requires. You are not done until this is done.

## When a fix spec's root cause proves wrong

An implementer on a fix spec stops and reports when the regression test passes before the fix, or when three attempts have failed, as `## Fixing a bug` in `tdd` says. Either report means the root cause is probably wrong, and the issue goes back to `/diagnose` rather than to another implementer:

1. Dispatch no more slices.
2. Comment on the issue with the implementer's evidence: what each attempt changed and the output it left, or the regression test's passing output from before the fix.
3. Make the label move `docs/agents/labels.md` gives for `/implement` sending back a fix spec.
4. File the bugs and clean up, as the first and last items of step 10 say. Leave any draft PR in draft.
5. Tell the user that `/diagnose` takes the issue from here.

Step 8's rule for a failing suite stays as it is: a full suite that fails after the fix went green is a job for an implementer, not a reason to send the fix spec back.

---

Adapted from `implement` in [mattpocock/skills](https://github.com/mattpocock/skills), by Matt Pocock, MIT. See [LICENSE](./LICENSE).
