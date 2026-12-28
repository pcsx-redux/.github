# pcsx-redux/.github

Shared workflows for the pcsx-redux organization.

`dup-check.yml` reports the duplicated code a pull request writes: a new copy of a block, or the same edit made in two copies that were already there. It scans the head with jscpd, scans the merge base only if something on the changed lines is duplicated, and reports as warning annotations plus one PR comment. A pull request from a fork gets the annotations only. It never fails the build.

Copy this to `.github/workflows/dup-check.yml`, pinned to a commit of this repository:

```yaml
name: Duplicate check

on:
  pull_request:
    paths-ignore: ["**/*.md", "**/*.po", "**/*.txt", "**/*.png"]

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

## clangd

`clangd.yml` opens every C and C++ file (`.c .cc .cpp .cxx .h .hh .hpp .hxx`) of a repository with a pinned clangd, from a fresh clone with its submodules, and fails when one has an error. That is what someone sees who clones the repository and opens it in an editor. The flags come from the repository's `compile_flags.txt` and `.clangd`, and clangd's arguments from its `.vscode/settings.json`.

```yaml
name: clangd

on:
  push:
    branches: [main]
  pull_request:

permissions:
  contents: read

jobs:
  clangd:
    uses: pcsx-redux/.github/.github/workflows/clangd.yml@<commit>
    with:
      mips: true
```

All inputs are optional: `mips` installs a MIPS compiler, `packages` other Ubuntu packages, `prepare` runs commands first, for headers the build generates, `ignore` leaves files out by a regular expression, and `only` picks the ones to open in a repository too large for all. `jobs` is how many clangd run at a time, for files that take a lot of memory. Ubuntu has no `g++-multilib` beside a MIPS compiler; for the headers of 32-bit PC programs, `libc6-dev-i386` is enough.

`test/clangd.sh` runs it on small made-up repositories, with the `clangd` on `PATH`. Run it after any change to the workflow.
