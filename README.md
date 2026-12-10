# pcsx-redux/.github

Shared workflows for the pcsx-redux organization.

`dup-check.yml` reports duplicated code that a pull request adds. It runs jscpd on the merge base and on the head, keeps only clones that are new and touch lines the PR added, and reports them as warning annotations plus one PR comment. It is advisory and never fails the build. Ignore lists and thresholds come from the calling repository's `.jscpd.json`.

```yaml
name: Duplicate check
on: pull_request
jobs:
  dup-check:
    uses: pcsx-redux/.github/.github/workflows/dup-check.yml@main
    permissions:
      contents: read
      pull-requests: write
```
