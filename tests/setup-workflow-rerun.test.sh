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
HOOK_STEP_2=$(section '### The hook' | grep '^2\. ' | commands)
HOOK_STEP_5=$(section '### The hook' | grep '^5\. ' | commands)
FRAGMENT_WRITE=$(printf '%s\n' "$FRAGMENTS" | grep '^git -C \$SKILLS show ')
FRAGMENT_LF=$(printf '%s\n' "$FRAGMENTS" | grep -F "tr -d '\\r'")
FRAGMENT_MERGE=$(printf '%s\n' "$FRAGMENTS" | grep -E "tr -d '|^git merge-file ")
HOOK_LOG=$(printf '%s\n' "$HOOK_STEP_2" | grep '^git -C \$SKILLS log ')
HOOK_SHOW=$(printf '%s\n' "$HOOK_STEP_2" | grep '^git -C \$SKILLS show ')
HOOK_DIFF=$(printf '%s\n' "$HOOK_STEP_2" | grep '^git diff --no-index --quiet ')
HOOK_MERGE=$(printf '%s\n' "$HOOK_STEP_5" | grep -E "tr -d '|^git merge-file ")

# ---- Seam builder ----------------------------------------------------------

# make_rerun_repos: makes a throwaway skills clone, $SKILLS, whose fragment
# fragments/conventions.md and hook hooks/pre-push each change in a second
# commit, with BASE naming the first. Then makes a throwaway set-up repo,
# $REPO, whose copies docs/agents/conventions.md and .githooks/pre-push are
# the BASE versions with a local edit each. Pins TMPDIR to an empty directory,
# so a case can list every temporary file the commands leave, and makes
# $RERUN_TMP in it with mktemp -d, as SKILL.md asks. Where cygpath exists, as
# on Windows, $RERUN_TMP takes the form cygpath -m prints, as SKILL.md asks.
# Removes whatever an earlier call made first.
make_rerun_repos() {
	SKILLS="$WORK/skills"
	REPO="$WORK/repo"
	TMPDIR="$WORK/systmp"
	export TMPDIR
	rm -rf "$SKILLS" "$REPO" "$TMPDIR"
	mkdir -p "$TMPDIR"
	RERUN_TMP=$(mktemp -d)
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

# in_repo_root COMMAND: runs COMMAND from the repo root in a POSIX shell that
# has no SKILLS or RERUN_TMP variable, and returns its exit status.
in_repo_root() {
	(cd "$REPO" && env -u SKILLS -u RERUN_TMP sh -c "$1")
}

# exits_with STATUS COMMAND WHAT: runs COMMAND with in_repo_root. When it exits
# with other than STATUS, records WHAT as failed, with the exit status and
# output, and returns 1.
exits_with() {
	out=$(in_repo_root "$2" 2>&1)
	status=$?
	if [ "$status" -ne "$1" ]; then
		not_ok "$3" "exit status: $status
$out"
		return 1
	fi
}

# run_from_repo_root COMMANDS: runs each line of COMMANDS with in_repo_root,
# and records each one that exits non-zero.
run_from_repo_root() {
	printf '%s\n' "$1" > "$WORK/commands"
	while IFS= read -r c; do
		exits_with 0 "$c" "\`$c\` runs as written"
	done < "$WORK/commands"
}

# run_cleanup: runs the section's closing cleanup, rm -rf $RERUN_TMP.
run_cleanup() {
	rm -rf "$RERUN_TMP"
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

# expect_tmpdir_empty: TMPDIR holds nothing, so the commands left no temporary
# file behind.
expect_tmpdir_empty() {
	left=$(cd "$TMPDIR" && find . -mindepth 1 | sort)
	if [ -z "$left" ]; then
		ok 'the temp directory is empty after the cleanup'
	else
		not_ok 'the temp directory is empty after the cleanup' "$(
			for f in $left; do
				printf '%s  (%s)\n' "$f" "$(head -c 60 "$TMPDIR/$f" 2> /dev/null | tr '\n' ' ')"
			done
		)"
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

CASE="the hook's version search"
expect_count "$HOOK_STEP_2" 3 'commands that list, write and compare the past versions of the hook'
make_rerun_repos
compared=0
commits=$(in_repo_root "$(fill "$HOOK_LOG")")
for commit in $commits; do
	show=$(fill "$HOOK_SHOW" | sed "s/<commit>/$commit/g")
	# Before this fix, step 2 named no file for a version, and its git diff
	# left <file> for the agent to fill. The second branch and the <file> fill
	# run that older text: the agent makes each file with mktemp, as the LF
	# conversion then did, so the case fails on the files left behind.
	case "$show" in
	*'> '*) file=${show##*> } ;;
	*) file=$(mktemp) && show="$show > $file" ;;
	esac
	run_from_repo_root "$show"
	diff=$(fill "$HOOK_DIFF" | sed -e "s/<commit>/$commit/g" -e "s|<file>|$file|g")
	if exits_with 1 "$diff" "\`$diff\` finds the copy differs"; then
		compared=$((compared + 1))
	fi
done
if [ "$compared" -eq 2 ]; then
	ok 'the copy is compared with both past versions'
else
	not_ok 'the copy is compared with both past versions' "compared with $compared"
fi
run_cleanup
expect_tmpdir_empty

CASE='the LF conversion when tr fails'
expect_count "$FRAGMENT_LF" 1 'command that converts the copy to LF'
make_rerun_repos
rm "$REPO/docs/agents/conventions.md"
if in_repo_root "$(fill "$FRAGMENT_LF")" 2> /dev/null; then
	not_ok 'the conversion fails when the copy is missing'
else
	ok 'the conversion fails when the copy is missing'
fi
run_cleanup
expect_tmpdir_empty

finish
