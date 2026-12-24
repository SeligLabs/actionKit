#!/usr/bin/env bash
# Tests next-version.sh and release-bump.sh against throwaway repositories.
set -euo pipefail

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.com
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.com
FAILED=0
N=0

repo() { # a new repository; with an argument, its first commit is tagged so
  N=$((N + 1))
  mkdir "$TMP/$N"
  cd "$TMP/$N"
  git init -q -b main
  commit "First"
  if [[ $# -gt 0 ]]; then git tag "$1"; fi
}
commit() { git commit -q --allow-empty -m "$1"; }

expect() { # <what> <TAG> <BUMP> [NAME=value ...] -- a run's outputs
  local what=$1 tag=$2 bump=$3 out
  shift 3
  : >"$TMP/out"
  if ! env GITHUB_OUTPUT="$TMP/out" "$@" "$HERE/next-version.sh" >"$TMP/log" 2>&1; then
    out="failed: $(cat "$TMP/log")"
  else
    out="$(sed -n 's/^TAG=//p' "$TMP/out") $(sed -n 's/^BUMP=//p' "$TMP/out")"
  fi
  if [[ "$out" == "$tag $bump" ]]; then
    echo "ok    $what"
  else
    echo "FAIL  $what: expected '$tag $bump', got '$out'"
    FAILED=1
  fi
}
refuse() { # <what> [NAME=value ...] -- a run that must fail
  local what=$1
  shift
  if env GITHUB_OUTPUT=/dev/null "$@" "$HERE/next-version.sh" >/dev/null 2>&1; then
    echo "FAIL  $what: expected an error"
    FAILED=1
  else
    echo "ok    $what"
  fi
}

repo v1.2.3
commit "Add a thing"
expect "no marker is a patch" v1.2.4 patch BUMP=auto
expect "the default is still patch" v1.2.4 patch
commit "Add a feature [release minor]"
expect "a minor marker" v1.3.0 minor BUMP=auto
expect "the default ignores markers" v1.2.4 patch
expect "a chosen bump beats the markers" v1.2.4 patch BUMP=patch
commit "Fix the check that failed"
expect "a marker outlives a later push" v1.3.0 minor BUMP=auto
commit "[release major] Change the contract"
commit "Another feature [release minor]"
expect "the largest marker wins" v2.0.0 major BUMP=auto
git tag v2.0.0
commit "Fix"
expect "a released marker is spent" v2.0.1 patch BUMP=auto

repo v1.0.0
commit $'Docs\n\nMentions [release major] in its body.'
commit $'Docs\nand [release minor] on the second line'
expect "only the first line counts" v1.0.1 patch BUMP=auto

repo v1.0.0
commit "Feature [release minor]"
git checkout -q --detach
commit "Release v1.1.0"
git tag v1.1.0
git checkout -q main
expect "a tag on a release commit off main" v1.1.1 patch BUMP=auto

repo v1.0.0
git checkout -q -b topic
commit "Feature [release minor]"
git checkout -q main
git merge -q --no-ff -m "Merge topic" topic
expect "a marker inside a merged branch" v1.1.0 minor BUMP=auto

repo
expect "a first release" v0.0.1 patch BUMP=auto INITIAL=v0.0.0
commit "Start versioning [release major]"
expect "a first release with a marker" v1.0.0 major BUMP=auto INITIAL=v0.0.0
refuse "no tag and no INITIAL" BUMP=auto

repo v1.0.0
git tag v1
git tag v1.20
git tag v3.0.0+4
commit "Feature [release minor]"
expect "moving, legacy and build tags are passed over" v1.1.0 minor BUMP=auto
refuse "an unknown bump" BUMP=huge
echo '{"version":"1.5.0"}' >version.json
expect "a new version in FILE wins" v1.5.0 "" BUMP=auto FILE=version.json
echo '{"version":"1.0.0"}' >version.json
expect "a released version in FILE advances" v1.1.0 minor BUMP=auto FILE=version.json

git clone -q --depth 1 "file://$TMP/$N" "$TMP/shallow"
cd "$TMP/shallow"
refuse "a shallow clone" BUMP=auto

exit "$FAILED"
