#!/bin/sh
# Tests the pre-push hook the way git runs it: as a command inside a repo, with
# ref lines on standard input. Each check looks only at the exit status and the
# message a person pushing would see.
#
# Run from anywhere:  sh tests/pre-push.test.sh

HOOKS="$(cd "$(dirname "$0")/.." && pwd)/skills/setup-workflow/hooks"
HOOK="$HOOKS/pre-push"
FORMAT="$HOOKS/testing-seams-format.md"
WORK=$(mktemp -d)
trap 'cd / && rm -rf "$WORK"' EXIT
ZERO=0000000000000000000000000000000000000000
repos=0
passed=0
failed=0

# ---- Seam builder ----------------------------------------------------------

# seams_file PATTERNS PATH...
# Prints a testing seams file that opens with the header from the format
# reference file, lists PATTERNS, a space-separated list of test file
# patterns, and has one seam entry for each PATH.
seams_file() {
	line='Test file patterns:'
	set -f
	for pattern in $1; do
		line="$line \`$pattern\`"
	done
	set +f
	shift
	sed '1,/^---$/d' "$FORMAT"
	printf '\n%s\n' "$line"
	for path in "$@"; do
		printf '\n## A module\n\n- Module: a module.\n- Interface: its interface.\n- Path: `%s`\n- Covers: what it covers.\n- Misses: what it misses.\n- Seam builder: its builder.\n' "$path"
	done
}

# make_repo SEAMS [STEP...]
# Makes a throwaway repo and moves the shell into it. Its first commit holds a
# README and, unless SEAMS is empty, a TESTING-SEAMS.md holding SEAMS. The
# remote has that commit. Each STEP after it is one more commit:
#   add PATH       adds a file
#   edit PATH      changes a file
#   move OLD NEW   moves a file
#   seams TEXT     replaces TESTING-SEAMS.md with TEXT
#   merge-default PATH
#                  the remote's default branch gains a commit that adds PATH,
#                  and the branch merges it
# The step "remote" makes the remote have every commit so far, and the step
# "empty-remote" makes it have none, as a remote nobody has pushed to.
make_repo() {
	repos=$((repos + 1))
	REPO="$WORK/repo$repos"
	git init -q "$REPO" || exit 1
	cd "$REPO" || exit 1
	git config user.name 'Test'
	git config user.email 'test@example.invalid'
	git config commit.gpgsign false
	git config core.autocrlf false
	git config core.hooksPath "$WORK/no-hooks"
	git remote add origin https://example.invalid/repo.git

	echo 'A throwaway repo.' > README.md
	if [ -n "$1" ]; then
		printf '%s\n' "$1" > TESTING-SEAMS.md
	fi
	git add -A && git commit -q -m 'Start the repo' || exit 1
	remote_has
	shift

	for step in "$@"; do
		verb=${step%% *}
		rest=${step#* }
		case $verb in
		add)
			mkdir -p "$(dirname "$rest")"
			echo 'echo a test' > "$rest"
			;;
		edit)
			echo 'echo an edit' >> "$rest"
			;;
		move)
			new=${rest#* }
			mkdir -p "$(dirname "$new")"
			git mv "${rest%% *}" "$new"
			;;
		seams)
			printf '%s\n' "$rest" > TESTING-SEAMS.md
			;;
		remote)
			remote_has
			continue
			;;
		empty-remote)
			git update-ref -d refs/remotes/origin/main
			continue
			;;
		merge-default)
			branch=$(git symbolic-ref --short HEAD)
			git checkout -q --detach refs/remotes/origin/main || exit 1
			mkdir -p "$(dirname "$rest")"
			echo 'echo a test' > "$rest"
			git add -A && git commit -q -m "$step" || exit 1
			git update-ref refs/remotes/origin/main HEAD
			git checkout -q "$branch" || exit 1
			git merge -q --no-edit refs/remotes/origin/main || exit 1
			continue
			;;
		*)
			echo "make_repo: unknown step '$step'" >&2
			exit 1
			;;
		esac
		git add -A && git commit -q -m "$step" || exit 1
	done
}

# remote_has: the remote has every commit so far.
remote_has() {
	REMOTE_SHA=$(git rev-parse HEAD)
	git update-ref refs/remotes/origin/main "$REMOTE_SHA"
}

# push BRANCH [new]
# Runs the hook for a push of HEAD to BRANCH. The remote has BRANCH at its
# last commit, or doesn't have it yet when the second argument is "new".
push() {
	if [ "$2" = new ]; then
		base=$ZERO
	else
		base=$REMOTE_SHA
	fi
	run_hook "refs/heads/$1 $(git rev-parse HEAD) refs/heads/$1 $base"
}

# run_hook LINES: runs the hook with LINES on standard input.
run_hook() {
	OUT=$(printf '%s\n' "$1" | "$HOOK" origin https://example.invalid/repo.git 2>&1)
	STATUS=$?
}

# ---- Assertions ------------------------------------------------------------

ok() {
	passed=$((passed + 1))
	echo "ok - $CASE: $1"
}

not_ok() {
	failed=$((failed + 1))
	echo "not ok - $CASE: $1"
	echo "  exit status: $STATUS"
	printf '%s\n' "$OUT" | sed 's/^/  | /'
}

expect_pass() {
	if [ "$STATUS" -eq 0 ]; then ok 'the push passes'; else not_ok 'the push passes'; fi
}

expect_reject() {
	if [ "$STATUS" -ne 0 ]; then ok 'the push is rejected'; else not_ok 'the push is rejected'; fi
}

expect_silent() {
	if [ -z "$OUT" ]; then ok 'the hook prints nothing'; else not_ok 'the hook prints nothing'; fi
}

# expect_says TEXT: the message contains TEXT on one line.
expect_says() {
	if printf '%s\n' "$OUT" | grep -Fq -- "$1"; then
		ok "the message says \"$1\""
	else
		not_ok "the message says \"$1\""
	fi
}

# expect_not_says TEXT: no line of the message contains TEXT.
expect_not_says() {
	if printf '%s\n' "$OUT" | grep -Fq -- "$1"; then
		not_ok "the message doesn't say \"$1\""
	else
		ok "the message doesn't say \"$1\""
	fi
}

# ---- Cases -----------------------------------------------------------------

CASE='a branch deletion'
make_repo "$(seams_file '*.test.sh' tests/)" 'add lib/a.test.sh'
run_hook "(delete) $ZERO refs/heads/bad-name $REMOTE_SHA"
expect_pass
expect_silent

CASE='a tag push'
make_repo "$(seams_file '*.test.sh' tests/)" 'add lib/a.test.sh'
run_hook "refs/tags/v1 $(git rev-parse HEAD) refs/tags/v1 $ZERO"
expect_pass
expect_silent

CASE='a badly named branch'
make_repo ''
push bad-name
expect_reject
expect_says "Push rejected: 'bad-name' must be named <type>/<issue>-<slug>, like feat/42-parse-wallet-header."
expect_says 'Types: feat, fix, refactor, perf, test, docs, chore. Rename with: git branch -m <new-name>'

CASE='a well-named branch'
make_repo ''
push fix/1-some-name
expect_pass
expect_silent

CASE='no testing seams file'
make_repo '' 'add lib/a.test.sh'
push feat/1-add-tests
expect_pass
expect_silent

CASE='a test file added under a listed path'
make_repo "$(seams_file '*.test.sh' tests/)" 'add tests/a.test.sh'
push feat/1-add-tests
expect_pass
expect_silent

CASE='a test file added outside every listed path'
make_repo "$(seams_file '*.test.sh' tests/ tools/hooks/)" 'add lib/a.test.sh' 'add lib/notes.md'
push feat/1-add-tests
expect_reject
expect_says "Push rejected: 'feat/1-add-tests' adds test files outside the paths TESTING-SEAMS.md lists:"
expect_says '  lib/a.test.sh'
expect_not_says 'lib/notes.md'
expect_says '  tests/'
expect_says '  tools/hooks/'
expect_says 'Move each test to a listed testing seam. If none fits, stop and report it.'

CASE='an edit to an existing test file outside the listed paths'
make_repo "$(seams_file '*.test.sh' tests/)" 'add lib/a.test.sh' remote 'edit lib/a.test.sh'
push feat/1-edit-tests
expect_pass
expect_silent

CASE='a test file moved to an unlisted path'
make_repo "$(seams_file '*.test.sh' tests/)" 'add tests/a.test.sh' remote 'move tests/a.test.sh lib/a.test.sh'
push feat/1-move-tests
expect_reject
expect_says '  lib/a.test.sh'

CASE='a new branch that adds an unlisted test file'
make_repo "$(seams_file '*.test.sh' tests/)" 'add old/a.test.sh' remote 'add lib/b.test.sh'
push feat/1-new-branch new
expect_reject
expect_says '  lib/b.test.sh'
expect_not_says 'old/a.test.sh'

CASE='a new branch at a commit the remote has'
make_repo "$(seams_file '*.test.sh' tests/)" 'add old/a.test.sh' remote
push feat/1-new-branch new
expect_pass
expect_silent

CASE='a push that merges an unlisted test file the default branch already has'
make_repo "$(seams_file '*.test.sh' tests/)" 'add lib/notes.md' 'merge-default old/a.test.sh'
push feat/1-merge-default
expect_pass
expect_silent

CASE='a push that merges the default branch and adds an unlisted test file'
make_repo "$(seams_file '*.test.sh' tests/)" 'add lib/b.test.sh' 'merge-default old/a.test.sh'
push feat/1-merge-default
expect_reject
expect_says '  lib/b.test.sh'
expect_not_says 'old/a.test.sh'

CASE='a push that moves a branch to a commit the default branch has'
make_repo "$(seams_file '*.test.sh' tests/)" 'merge-default old/a.test.sh'
push feat/1-merge-default
expect_pass
expect_silent

CASE='a push to a remote that has none of its commits'
make_repo '' 'add old/a.test.sh' "seams $(seams_file '*.test.sh' tests/)" empty-remote
push feat/1-first-push new
expect_pass
expect_not_says 'old/a.test.sh'
expect_says "Skipped the TESTING-SEAMS.md check on 'feat/1-first-push', because the remote has none of its commits to measure the push against."

CASE='one push that adds a seam entry and a test file under its path'
make_repo "$(seams_file '*.test.sh' tests/)" "seams $(seams_file '*.test.sh' tests/ tools/)" 'add tools/a.test.sh'
push feat/1-add-seam
expect_pass
expect_silent

CASE='an unreadable test file patterns line'
make_repo "$(seams_file '*.test.sh' tests/ | sed 's/^Test file patterns:.*/Test file patterns: *.test.sh/')" 'add tests/a.test.sh'
push feat/1-add-tests
expect_reject
expect_says "Push rejected: the TESTING-SEAMS.md in 'feat/1-add-tests' has a test file patterns line the hook can't read:"
expect_says '  Test file patterns: *.test.sh'
expect_says 'Write it as: Test file patterns: `*.test.ts` `test_*.py`'

CASE='no test file patterns line'
make_repo "$(seams_file '*.test.sh' tests/ | sed '/^Test file patterns:/d')" 'add tests/a.test.sh'
push feat/1-add-tests
expect_reject
expect_says "Push rejected: the TESTING-SEAMS.md in 'feat/1-add-tests' has no test file patterns line."

CASE='an unreadable path line'
make_repo "$(seams_file '*.test.sh' tests/ lib/ | sed 's/^- Path: `lib\/`/- path: lib/')" 'add tests/a.test.sh'
push feat/1-add-tests
expect_reject
expect_says "Push rejected: the TESTING-SEAMS.md in 'feat/1-add-tests' has a path line the hook can't read:"
expect_says '  - path: lib'
expect_says 'Write it as: - Path: `tests/`'

CASE='a repo with two test file patterns'
make_repo "$(seams_file '*.test.sh test_*.py' tests/)" 'add lib/a.test.sh' 'add lib/test_b.py' 'add tests/test_c.py' 'add lib/c.py'
push feat/1-add-tests
expect_reject
expect_says '  lib/a.test.sh'
expect_says '  lib/test_b.py'
expect_not_says 'tests/test_c.py'
expect_not_says 'lib/c.py'

CASE='a test file added under a listed path that holds a space'
make_repo "$(seams_file '*.test.sh' 'my tests/')" 'add my tests/a.test.sh'
push feat/1-add-tests
expect_pass
expect_silent

CASE='a rejection that lists a path that holds a space'
make_repo "$(seams_file '*.test.sh' 'my tests/')" 'add lib/a.test.sh'
push feat/1-add-tests
expect_reject
expect_says '  lib/a.test.sh'
expect_says '  my tests/'

echo "$passed passed, $failed failed"
[ "$failed" -eq 0 ]
