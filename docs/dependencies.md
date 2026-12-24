# Dependencies

Template: none
Changes land by: push to main
Checks: in `condition/` and in `read-json-file/`, `corepack yarn@1.22.22 install --frozen-lockfile && corepack yarn@1.22.22 build`, then `git diff --exit-code -- condition/dist read-json-file/dist`; `bash next-version/test.sh`; `bash tag-release/test.sh`; `bash -n` and `shellcheck` on every shell script touched

## Held back

| Upgrade | Why | Revisit when |
| --- | --- | --- |

## Notes

- The only CI checks are `next-version/test.sh` and `tag-release/test.sh`, which `release.yml` runs before it tags, and a push to main is itself a release: unless it touches only `**.md`, `LICENSE`, `.gitignore` or `release.yml`, `release.yml` cuts the next patch (or the minor or major a commit title asks for) and moves `v1`, which every caller runs. Test before committing; nothing else stands between the push and the callers.
- `condition/` and `read-json-file/` have Yarn 1 lockfiles. Use `corepack yarn@1.22.22`, never a newer `yarn`, and commit the rebuilt `dist/index.js` whenever their dependencies move.
- `invalidate-cloudfront/invalidate.sh` downloads jq at run time, so its pin (1.8.2) lives in the script: the version gate, the download URL and the name the binary is saved under, with the tool list in `invalidate-cloudfront/README.md`. Move all four together.
  - The gate is an exact match on `jq --version`, so the runner's own jq is used only when it is that very version. No hosted Ubuntu image has it yet (22.04 ships 1.6, 24.04 ships 1.7, 26.04 ships 1.8.1), so the download happens on every run.
  - The assets it asks for, `jq-linux64` and `jq-osx-amd64`, are jq's old names. 1.8.2 still publishes them as copies of `jq-linux-amd64` and `jq-macos-amd64`; check that a new release still has them before moving the pin.
  - To test a move without AWS: run the script's own jq line under the old and the new binary on sample `PATHS` values and compare the output. Never run the script against a real distribution to test it.
- `sanity-vercel.yml` passes `app-id` to `actions/create-github-app-token`, deprecated since v3.1.0 in favour of `client-id`. It still works with `private-key` (only OIDC needs `client-id`), but every run shows a deprecation warning. It stays on purpose: moving means the selig-labs-infra App's Client ID in place of the numeric `github-app-id` (5985752), an input callers may pass, so it is the owner's call. Do not swap the App ID into `client-id`; they are different values.
- `branch-name/action.yml` still uses the deprecated `::set-output` command. It is not a version and was left alone.

## Log

- 2026-11-27: routine (the `release-notes` README example now shows `actions/checkout@v7`); nothing else was behind in range. Security: jq 1.6 → 1.8.2 in `invalidate-cloudfront/invalidate.sh`, past the 20 advisories filed against 1.8.1 and older (three high: GHSA-cfh2-vwfq-qfmm, GHSA-wwj8-gxm6-jc29, GHSA-q3h9-m34w-h76f) and the ones fixed in 1.8.0 and 1.8.1. Removed the two Dockerfiles nothing used (`invalidate-cloudfront/`, `s3-deploy/`): their base, `pahud/awscli:with-bash`, was last pushed in 2019 and has no newer tag.
- 2026-11-27: added `next-version` (the next vX.Y.Z from tags; `release.yml` now uses it) and `commit-version` (commits a release's version to the default branch, releasing only the newest commit, safe to re-run). Both scripts pass shellcheck and were exercised against a throwaway remote: a normal release, a re-run after the version commit landed, an already-stamped file, and a branch that moved on.
- 2026-11-28: `sanity-vercel.yml` skips the Sanity type-freshness check when the repository has no `apps/studio`, so a site made without Sanity can use the pipeline with `projects: '["web"]'`.
- 2026-11-28: `next-version` can take the version from a file (`FILE`, `FIELD`): released as written when its tag is free, advanced by `BUMP` when it is taken, never below the newest tag. Tested against a throwaway repository: tag taken, tag free, a lower version, a malformed one, none in the file, and no `FILE`.
- 2026-12-20: routine: `@vercel/ncc` 0.45.0 → 0.45.1 in `condition/` and `read-json-file/`, `dist/` rebuilt; nothing else was behind in range. Major: `actions/create-github-app-token` v2 → v3 in `sanity-vercel.yml` (Node 24 runtime; inputs and outputs unchanged, `app-id` kept though deprecated).
- 2026-12-24: `release-bump` reads `[release minor]` and `[release major]` from the titles of the commits since the last release; `next-version` uses it with `BUMP: auto` and gained a `BUMP` output, and `sanity-vercel.yml` picks its `version:*` script with it. `next-version/test.sh` covers both scripts against throwaway repositories.
- 2026-12-24: `tag-release` can move the major tag to the release it makes (`MAJOR_TAG: "true"`), in place of the step in `release.yml`; terraformKit and deploykit use it too, so all three kits are pinned by major. `tag-release/test.sh` covers it.
