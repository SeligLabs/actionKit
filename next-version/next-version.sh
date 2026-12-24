#!/usr/bin/env bash
# Works out the next vX.Y.Z from the newest tag of that shape. Moving major
# tags (v1) and build tags (v1.2.3+4) are not releases and are passed over.
set -euo pipefail

: "${BUMP:=patch}"
: "${INITIAL:=}"
: "${FILE:=}"
: "${FIELD:=.version}"

if [[ "$(git rev-parse --is-shallow-repository)" == "true" ]]; then
  echo "::error::Check out with fetch-depth: 0 — the version comes from the tags."
  exit 1
fi

PREVIOUS=$(git tag --list 'v[0-9]*.[0-9]*.[0-9]*' --sort=-v:refname |
  grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | head -n1 || true)

if [[ -z "$PREVIOUS" ]]; then
  if [[ -z "$INITIAL" ]]; then
    echo "::error::No vX.Y.Z tag to advance from. Set INITIAL (for example v0.0.0) to start one."
    exit 1
  fi
  if [[ ! "$INITIAL" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "::error::INITIAL must look like v0.0.0, not '$INITIAL'."
    exit 1
  fi
  BASE=$INITIAL
else
  BASE=$PREVIOUS
fi

# With FILE, the version written there is the truth: released as written
# when its tag is still free, so a minor or major bump is an edit to the
# file. When its tag is taken (the usual case: the file still holds the
# last release), it advances by BUMP like any other run. It never goes
# below the newest tag.
if [[ -n "$FILE" ]]; then
  [[ -f "$FILE" ]] || { echo "::error::FILE $FILE does not exist."; exit 1; }
  AUTHORED=$(jq -r "$FIELD // empty" "$FILE") || { echo "::error::Could not read $FIELD from $FILE."; exit 1; }
  if [[ -n "$AUTHORED" ]]; then
    if [[ ! "$AUTHORED" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
      echo "::error::$FILE holds '$AUTHORED' at $FIELD, not a version such as 1.4.0."
      exit 1
    fi
    NEWEST=$(printf '%s\n%s\n' "${PREVIOUS#v}" "$AUTHORED" | grep -v '^$' | sort -V | tail -n1)
    if [[ "$NEWEST" == "$AUTHORED" ]] && ! git rev-parse --quiet --verify "refs/tags/v$AUTHORED" >/dev/null; then
      {
        echo "TAG=v$AUTHORED"
        echo "VERSION=$AUTHORED"
        echo "MAJOR=v${AUTHORED%%.*}"
        echo "PREVIOUS=$PREVIOUS"
        echo "AUTHORED=true"
        echo "BUMP="
      } >> "${GITHUB_OUTPUT:-/dev/stdout}"
      echo "Next version: v$AUTHORED, as written in $FILE (previous: ${PREVIOUS:-none})"
      exit 0
    fi
    if [[ "$NEWEST" == "$AUTHORED" ]]; then
      BASE=v$AUTHORED
    else
      echo "$FILE says $AUTHORED, below the newest tag $PREVIOUS; advancing from the tag."
    fi
  fi
fi

# The commits since the last release say which part to advance.
if [[ "$BUMP" == "auto" ]]; then
  BUMP=$("$(dirname "${BASH_SOURCE[0]}")/../release-bump/release-bump.sh" "$PREVIOUS")
fi

IFS=. read -r MAJOR MINOR PATCH <<< "${BASE#v}"
case "$BUMP" in
  major) MAJOR=$((MAJOR + 1)); MINOR=0; PATCH=0 ;;
  minor) MINOR=$((MINOR + 1)); PATCH=0 ;;
  patch) PATCH=$((PATCH + 1)) ;;
  *)
    echo "::error::BUMP must be auto, patch, minor or major, not '$BUMP'."
    exit 1
    ;;
esac

VERSION=$MAJOR.$MINOR.$PATCH
{
  echo "TAG=v$VERSION"
  echo "VERSION=$VERSION"
  echo "MAJOR=v$MAJOR"
  echo "PREVIOUS=$PREVIOUS"
  echo "AUTHORED=false"
  echo "BUMP=$BUMP"
} >> "${GITHUB_OUTPUT:-/dev/stdout}"
echo "Next version: v$VERSION, a $BUMP release (previous: ${PREVIOUS:-none})"
