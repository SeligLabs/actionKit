#!/usr/bin/env bash
# Prints which part of the version the commits after SINCE ask for: major when
# any title carries "[release major]", else minor for "[release minor]", else
# patch. SINCE is the last release's tag; empty reads the whole history.
#
# Everything since the last release counts, not just the latest push, so a
# marker isn't lost when its own push failed its checks. Only a message's first
# line counts, so a body that mentions a marker can't release by accident.
set -euo pipefail

SINCE=${1-${SINCE:-}}

if [[ "$(git rev-parse --is-shallow-repository)" == "true" ]]; then
  echo "::error::Check out with fetch-depth: 0 — the bump comes from the commits since the last release." >&2
  exit 1
fi

RANGE=HEAD
if [[ -n "$SINCE" ]]; then
  git rev-parse --quiet --verify "$SINCE^{commit}" >/dev/null || {
    echo "::error::SINCE $SINCE is not a tag or commit here." >&2
    exit 1
  }
  RANGE="$SINCE..HEAD"
fi

# Captured first, so a failing git log stops the script. Not %s, which folds a
# title's following lines into it when no blank line separates them.
COMMITS=$(git rev-list "$RANGE")
BUMP="patch"
while read -r commit; do
  [[ -n "$commit" ]] || continue
  message=$(git log -1 --format=%B "$commit")
  title=${message%%$'\n'*}
  if [[ "$title" == *"[release major]"* ]]; then
    BUMP=major
    break
  elif [[ "$title" == *"[release minor]"* ]]; then
    BUMP=minor
  fi
done <<<"$COMMITS"

echo "$BUMP"
