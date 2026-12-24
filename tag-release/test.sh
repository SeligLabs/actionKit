#!/usr/bin/env bash
# Tests major-tag.sh against a throwaway remote.
set -euo pipefail

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.com
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.com
FAILED=0

git init -q --bare "$TMP/remote"
git init -q -b main "$TMP/work"
cd "$TMP/work"
git remote add origin "$TMP/remote"

release() { git commit -q --allow-empty -m "$1"; git tag "$1"; git push -q origin "$1"; }
move() { TAG=$1 "$HERE/major-tag.sh" >/dev/null; }
expect() { # <what> <major> <tag> -- where the remote's major tag points
  local got want
  got=$(git ls-remote origin "refs/tags/$2" | cut -f1)
  want=$(git rev-parse "$3^{commit}")
  if [[ "$got" == "$want" ]]; then echo "ok    $1"; else echo "FAIL  $1: $2 is '$got', not $3"; FAILED=1; fi
}

release v1.0.0; move v1.0.0
expect "the first release makes the major tag" v1 v1.0.0
release v1.0.9; move v1.0.9
release v1.0.10; move v1.0.10
expect "a release moves it" v1 v1.0.10
move v1.0.10
expect "a re-run changes nothing" v1 v1.0.10
move v1.0.9
expect "a re-run of an older release doesn't move it back" v1 v1.0.10
release v2.0.0; move v2.0.0
expect "a major release starts its own" v2 v2.0.0
expect "and leaves the old one" v1 v1.0.10
git tag -f v1 v1.0.0 >/dev/null
release v1.1.0; move v1.1.0
expect "a stale local tag doesn't matter" v1 v1.1.0
if move v1.2.0+4 2>/dev/null; then echo "FAIL  a build tag is refused"; FAILED=1; else echo "ok    a build tag is refused"; fi

exit "$FAILED"
