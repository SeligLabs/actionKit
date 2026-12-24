#!/usr/bin/env bash
# Moves TAG's major tag (v1 for v1.4.2) to TAG and pushes it, so callers that
# pin the major get this release. Only forward: when a newer release of that
# major exists (a re-run of an old release), it stays. Safe to re-run.
set -euo pipefail

: "${TAG:?}"
if [[ ! "$TAG" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "::error::MAJOR_TAG needs a vX.Y.Z tag, not '$TAG'."
  exit 1
fi
MAJOR=${TAG%%.*}

git fetch --quiet --tags --force origin
NEWEST=$(git tag --list "$MAJOR.*" --sort=-v:refname | awk '/^v[0-9]+\.[0-9]+\.[0-9]+$/ && !n { n = $0 } END { print n }')
if [[ "$NEWEST" != "$TAG" ]]; then
  echo "::notice::$MAJOR stays: $NEWEST is newer than $TAG."
  exit 0
fi

git tag --force "$MAJOR" "$TAG^{commit}" >/dev/null
git push --quiet --force origin "refs/tags/$MAJOR"
echo "$MAJOR now points at $TAG."
echo "- **Callers:** \`$MAJOR\` now points at \`$TAG\`." >> "${GITHUB_STEP_SUMMARY:-/dev/null}"
