# Release Bump

Reads which part of the version to advance from commit titles. Needs `fetch-depth: 0`.

| In a commit's title | Release |
| ------------------- | ------- |
| nothing             | patch   |
| `[release minor]`   | minor   |
| `[release major]`   | major   |

- **Every commit since the last release counts,** and the largest marker wins. So a marker isn't lost when its push fails its checks and a later one fixes them.
- **Only the first line of a message counts.** A body that mentions a marker does nothing.
- **Pull requests:** a marker in the title works when the merge makes that title the commit's (a squash merge). Otherwise put it in one of the commits.

Most callers want [`next-version`](../next-version) with `BUMP: auto`, which runs this and works out the version. Use this action alone when something else does the bumping, as the [Sanity + Vercel workflow](../tag-release/README.md#sanity--vercel-workflow) does.

```yaml
- id: bump
  uses: SeligLabs/actionKit/release-bump@v1
  with:
    SINCE: v1.4.0
```

| Input   | Value                                                         | Default |
| ------- | ------------------------------------------------------------- | ------- |
| `SINCE` | The last release's tag. Unset: the whole history is read.     | none    |

| Output | Value                        |
| ------ | ---------------------------- |
| `BUMP` | `patch`, `minor` or `major`. |
