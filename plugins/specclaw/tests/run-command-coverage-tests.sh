#!/usr/bin/env bash
# 080: every plugins/*/bin command must be named by at least one test file.
set -u
cd "$(dirname "${BASH_SOURCE[0]}")/../../.." || exit 1
tests=plugins/specclaw/tests
allow=$tests/command-coverage-allowlist.txt

# Prints each given command that no test names. Not `grep -w`: it would count
# `specclaw-build-context` as a mention of `specclaw-build`.
untested() {
  local c
  for c in "$@"; do
    # tr: Windows checkouts give the allow-list CRLF endings.
    tr -d '\r' < "$allow" | grep -qxF -- "$c" && continue
    git grep -q --untracked -E "(^|[^A-Za-z0-9_-])$c(\$|[^A-Za-z0-9_-])" -- \
      'plugins/*/tests/*' ":!$tests/${0##*/}" ":!$allow" || echo "$c"
  done
}

# A check that cannot fail proves nothing.
[[ -n "$(untested specclaw-no-such-command)" ]] || { echo "FAIL: the check cannot detect an untested command"; exit 1; }

# .cmd shims share their command's name.
commands=$(git ls-files --cached --others --exclude-standard 'plugins/*/bin/*' \
  | grep -v -e '\.cmd$' -e '/__pycache__/' | sed 's|.*/||')
[[ -n "$commands" ]] || { echo "FAIL: found no commands"; exit 1; }

# shellcheck disable=SC2086  # command names have no spaces
missing=$(untested $commands)
if [[ -n "$missing" ]]; then
  # shellcheck disable=SC2086
  printf 'FAIL: no test names this command: %s\n' $missing
  exit 1
fi
echo "All commands are named by a test."
