#!/bin/sh
# Tests the re-run of setup-workflow on a repo that is already set up. It reads
# the commands out of the "Re-running on a repo that is already set up" section
# of skills/setup-workflow/SKILL.md, fills the names the section leaves to the
# agent, and runs them as written from the repo root in a POSIX shell, against
# a throwaway skills clone and a throwaway set-up repo.
#
# Run from anywhere:  sh tests/setup-workflow-rerun.test.sh

SKILL_MD="$(cd "$(dirname "$0")/.." && pwd)/skills/setup-workflow/SKILL.md"
. "$(dirname "$0")/test-lib.sh"

# ---- Reading the commands out of SKILL.md ----------------------------------

# section HEADING: prints the lines under the ### heading HEADING, up to the
# next ## or ### heading.
section() {
	awk -v h="$1" '$0 == h { on = 1; next } on && /^###? / { exit } on' "$SKILL_MD"
}

# commands: prints each backticked span on standard input, one per line.
commands() {
	grep -o '`[^`]*`' | tr -d '`'
}

FRAGMENTS=$(section '### Fragments' | commands)
HOOK_STEP_5=$(section '### The hook' | grep '^5\. ' | commands)
FRAGMENT_WRITE=$(printf '%s\n' "$FRAGMENTS" | grep '^git -C \$SKILLS show ')
FRAGMENT_MERGE=$(printf '%s\n' "$FRAGMENTS" | grep -E '^(t=\$\(mktemp\)|git merge-file )')
HOOK_MERGE=$(printf '%s\n' "$HOOK_STEP_5" | grep -E '^(t=\$\(mktemp\)|git merge-file )')

# ---- Seam builder ----------------------------------------------------------

# make_rerun_repos: makes a throwaway skills clone, $SKILLS, whose fragment
# fragments/conventions.md and hook hooks/pre-push each change in a second
# commit, with BASE naming the first. Then makes a throwaway set-up repo,
# $REPO, whose copies docs/agents/conventions.md and .githooks/pre-push are
# the BASE versions with a local edit each, and $RERUN_TMP, an empty directory
# outside both. Where cygpath exists, as on Windows, $RERUN_TMP takes the form
# cygpath -m prints, as SKILL.md asks.
make_rerun_repos() {
	SKILLS="$WORK/skills"
	REPO="$WORK/repo"
	RERUN_TMP="$WORK/tmp"
	mkdir -p "$RERUN_TMP"
	if command -v cygpath > /dev/null; then
		RERUN_TMP=$(cygpath -m "$RERUN_TMP")
	fi
	init_repo "$SKILLS"
	init_repo "$REPO"

	up="$SKILLS/skills/setup-workflow"
	mkdir -p "$up/fragments" "$up/hooks"
	printf 'line a\nline b\nline c\n' > "$up/fragments/conventions.md"
	printf '#!/bin/sh\necho check a\necho check b\n' > "$up/hooks/pre-push"
	git -C "$SKILLS" add -A && git -C "$SKILLS" commit -qm base
	BASE=$(git -C "$SKILLS" rev-parse --short HEAD)
	printf 'line a\nline b\nline c\nupstream line d\n' > "$up/fragments/conventions.md"
	printf '#!/bin/sh\necho check a\necho check b\necho upstream check c\n' > "$up/hooks/pre-push"
	git -C "$SKILLS" commit -qam upstream

	mkdir -p "$REPO/docs/agents" "$REPO/.githooks"
	printf 'local line 0\nline a\nline b\nline c\n' > "$REPO/docs/agents/conventions.md"
	printf '#!/bin/sh\necho local check\necho check a\necho check b\n' > "$REPO/.githooks/pre-push"
	git -C "$REPO" add -A && git -C "$REPO" commit -qm 'set up'
}

# fill COMMANDS: prints COMMANDS with $SKILLS and $RERUN_TMP written as the
# literal paths, and BASE, <fragment> and <name> filled for the conventions
# fragment, the way an agent fills them in.
fill() {
	printf '%s\n' "$1" | sed \
		-e "s|[\$]SKILLS|$SKILLS|g" \
		-e "s|[\$]RERUN_TMP|$RERUN_TMP|g" \
		-e "s/BASE:/$BASE:/g" \
		-e 's/<fragment>/conventions/g' \
		-e 's/<name>/conventions/g'
}

# run_from_repo_root COMMANDS: runs each line of COMMANDS from the repo root
# in a POSIX shell that has no SKILLS or RERUN_TMP variable, and records each
# one that exits non-zero.
run_from_repo_root() {
	printf '%s\n' "$1" > "$WORK/commands"
	while IFS= read -r c; do
		out=$(cd "$REPO" && env -u SKILLS -u RERUN_TMP sh -c "$c" 2>&1)
		status=$?
		if [ "$status" -ne 0 ]; then
			not_ok "\`$c\` runs as written" "exit status: $status
$out"
		fi
	done < "$WORK/commands"
}

# ---- Assertions ------------------------------------------------------------

# expect_count COMMANDS N WHAT: COMMANDS holds N lines.
expect_count() {
	count=$(printf '%s' "$1" | grep -c '')
	if [ "$count" -eq "$2" ]; then
		ok "SKILL.md gives $2 $3"
	else
		not_ok "SKILL.md gives $2 $3" "found $count:
$1"
	fi
}

# expect_holds FILE TEXT WHAT: FILE in the repo has a line holding TEXT.
expect_holds() {
	if grep -Fq -- "$2" "$REPO/$1"; then
		ok "$3"
	else
		not_ok "$3" "$(cat "$REPO/$1")"
	fi
}

# expect_only_change FILE: git status in the repo shows FILE modified and
# nothing else, so the re-run left no file of its own in the repo.
expect_only_change() {
	changes=$(git -C "$REPO" status --porcelain --untracked-files=all)
	if [ "$changes" = " M $1" ]; then
		ok "git status shows only $1 changed"
	else
		not_ok "git status shows only $1 changed" "$changes"
	fi
}

# ---- Cases -----------------------------------------------------------------

CASE='the fragment merge'
expect_count "$FRAGMENT_WRITE" 2 'commands that write the two versions of the fragment'
expect_count "$FRAGMENT_MERGE" 2 'commands that convert and merge the copy'
make_rerun_repos
run_from_repo_root "$(fill "$FRAGMENT_WRITE")"
run_from_repo_root "$(fill "$FRAGMENT_MERGE")"
expect_holds docs/agents/conventions.md 'upstream line d' 'the upstream change is merged into the copy'
expect_holds docs/agents/conventions.md 'local line 0' 'the local edit survives'
expect_only_change docs/agents/conventions.md
rm -rf "$WORK/skills" "$WORK/repo" "$WORK/tmp"

CASE='the hook merge'
expect_count "$HOOK_MERGE" 2 'commands that convert and merge the hook'
make_rerun_repos
# Step 5 writes the two versions in prose, with no command of its own. Write
# them to the paths its git merge-file command reads, resolved from the repo
# root.
merge=$(fill "$HOOK_MERGE" | grep '^git merge-file ')
base_file=$(cd "$REPO" && sh -c "set -- $merge; echo \"\$4\"")
other_file=$(cd "$REPO" && sh -c "set -- $merge; echo \"\$5\"")
(cd "$REPO" &&
	git -C "$SKILLS" show "$BASE:skills/setup-workflow/hooks/pre-push" > "$base_file" &&
	git -C "$SKILLS" show HEAD:skills/setup-workflow/hooks/pre-push > "$other_file")
run_from_repo_root "$(fill "$HOOK_MERGE")"
expect_holds .githooks/pre-push 'upstream check c' 'the upstream check is merged into the hook'
expect_holds .githooks/pre-push 'local check' 'the local check survives'
expect_only_change .githooks/pre-push

finish
