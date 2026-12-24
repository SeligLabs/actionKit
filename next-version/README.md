# Next Version

Works out the next `vX.Y.Z`. Needs `fetch-depth: 0`.

- **From the tags:** it advances the newest `vX.Y.Z` tag by `BUMP`. Moving major tags (`v1`) and build tags (`v1.2.3+4`) are passed over.
- **From a file:** with `FILE`, the version written there is the truth. When its tag is still free it is released as written, so a minor or major bump is an edit to the file. When its tag is taken (the file still holds the last release), it advances by `BUMP`. It never goes below the newest tag.
- **From commit titles:** with `BUMP: auto`, `[release minor]` or `[release major]` in the title of any commit since the last release picks the part, and no marker means a patch ([`release-bump`](../release-bump) has the rules). A version taken from `FILE` as written still wins.

```yaml
steps:
  - uses: actions/checkout@v7
    with:
      fetch-depth: 0
  - id: version
    uses: SeligLabs/actionKit/next-version@v1
    with:
      BUMP: ${{ inputs.bump || 'auto' }}
      INITIAL: v0.0.0
  - uses: SeligLabs/actionKit/tag-release@v1
    with:
      TAG: ${{ steps.version.outputs.TAG }}
```

| Input     | Value                                                                                  | Default |
| --------- | -------------------------------------------------------------------------------------- | ------- |
| `BUMP`    | `patch`, `minor`, `major`, or `auto` to read it from commit titles.                    | `patch` |
| `INITIAL` | Where to start when there is no `vX.Y.Z` tag yet, e.g. `v0.0.0`. Unset: fail instead. | none    |
| `FILE`    | A file holding the version, e.g. `package.json`.                                        | none    |
| `FIELD`   | The jq expression for the version in `FILE`.                                           | `.version` |

| Output     | Value                                                |
| ---------- | ---------------------------------------------------- |
| `TAG`      | The next tag, e.g. `v1.4.0`.                         |
| `VERSION`  | The same without the `v`, e.g. `1.4.0`.              |
| `MAJOR`    | Its major tag, e.g. `v1`.                            |
| `PREVIOUS` | The newest tag before this one, empty when there was none. |
| `AUTHORED` | `"true"` when the version was taken as written in `FILE`. |
| `BUMP`     | The part that was advanced, empty when `AUTHORED`.   |
