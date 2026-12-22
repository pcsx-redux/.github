# pcsx-redux/.github

Shared workflows for the pcsx-redux organization.

`dup-check.yml` reports the duplicated code a pull request writes: a new copy of a block, or the same edit made in two copies that were already there. It scans the head with jscpd, scans the merge base only if something on the changed lines is duplicated, and reports as warning annotations plus one PR comment. A pull request from a fork gets the annotations only. It never fails the build.

Copy this to `.github/workflows/dup-check.yml`, pinned to a commit of this repository:

```yaml
name: Duplicate check

on:
  pull_request:
    paths-ignore: ["**/*.md", "**/*.po", "**/*.txt", "docs/**", "i18n/**"]

permissions:
  contents: read
  pull-requests: write

jobs:
  dup-check:
    uses: pcsx-redux/.github/.github/workflows/dup-check.yml@<commit>
```

Ignore lists come from the calling repository's `.jscpd.json`. The globs need a leading `**/`: a bare `third_party/**` matches nothing.

```json
{
  "ignore": ["**/third_party/**", "**/*.json", "**/*.md", "**/*.yml"]
}
```

`test/dup-check.sh` runs the check on small made-up pull requests. Run it after any change to the workflow.
