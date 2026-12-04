# Setup shared by the test files in tests/. A test file sources it with
#   . "$(dirname "$0")/test-lib.sh"
# It makes $WORK, a throwaway directory removed on exit, and gives the
# functions below. Its name doesn't match *.test.sh, so nothing runs it alone.

WORK=$(mktemp -d)
trap 'cd / && rm -rf "$WORK"' EXIT
passed=0
failed=0

# init_repo DIR: makes a throwaway git repo at DIR whose commits need no
# signing key and whose files git leaves with the line endings they were
# written with.
init_repo() {
	git init -q "$1" || exit 1
	git -C "$1" config user.name 'Test'
	git -C "$1" config user.email 'test@example.invalid'
	git -C "$1" config commit.gpgsign false
	git -C "$1" config core.autocrlf false
}

# ok WHAT: records a check of the case $CASE that passed.
ok() {
	passed=$((passed + 1))
	echo "ok - $CASE: $1"
}

# not_ok WHAT [DETAIL]: records a check of the case $CASE that failed, and
# prints DETAIL under it.
not_ok() {
	failed=$((failed + 1))
	echo "not ok - $CASE: $1"
	[ -n "$2" ] && printf '%s\n' "$2" | sed 's/^/  | /'
	return 0
}

# finish: prints the count of checks that passed and failed, and exits
# non-zero when any failed.
finish() {
	echo "$passed passed, $failed failed"
	[ "$failed" -eq 0 ]
}
