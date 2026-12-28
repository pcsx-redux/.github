#!/bin/bash
# Runs the last step of clangd.yml on small made-up repositories.
# Needs git, jq, python3 with PyYAML, and the clangd to test on PATH.
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
fail=0

python3 - "$here/.github/workflows/clangd.yml" > "$work/open.sh" <<'PY'
import sys, yaml
print(yaml.safe_load(open(sys.argv[1]))["jobs"]["clangd"]["steps"][-1]["run"])
PY

expect() { # expect <case> <pass|fail> <text in the output> [ignore] [only]
    git add -A
    if IGNORE=${4:-} ONLY=${5:-} RUNNER_TEMP=$work bash -e "$work/open.sh" > "$work/log" 2>&1; then got=pass; else got=fail; fi
    if [ "$got" = "$2" ] && grep -qF -- "$3" "$work/log"; then echo "ok    $1"
    else echo "FAIL  $1: $got, wanted $2 with '$3'"; cat "$work/log"; fail=1; fi
}

git init -q "$work/repo"; cd "$work/repo"
echo 'int main() { return 0; }' > good.cpp
mkdir "with space"; echo 'int b(void) { return 1; }' > "with space/b.c"
expect "no errors" pass "2 files"
echo '#include "thing.hh"' > needs.cpp; mkdir inc; echo 'int thing();' > inc/thing.hh
expect "a header is not found" fail "needs.cpp"
expect "the file is ignored" pass "3 files" '^needs\.cpp$'
expect "nothing left to open" fail "0 files" .
expect "only one file" pass "1 files" "" '^good'
printf '%s\n' -Iinc > compile_flags.txt
expect "a flag finds the header" pass "4 files"
echo '-mabi=nonsense' >> compile_flags.txt
expect "clangd cannot start on the file" fail "good.cpp"
printf '%s\n' -Iinc > compile_flags.txt
echo 'namespace cxx { int in_a_header(); }' > cxx.h
expect "a C++ header read as C" fail "cxx.h"
printf 'If:\n  PathMatch: .*\\.h\nCompileFlags:\n  Add: [-xc++-header]\n' > .clangd
expect "the same, set right" pass "5 files"
mkdir .vscode; echo '{ "clangd.arguments": ["--no-such-flag"] }' > .vscode/settings.json
expect "the arguments from .vscode are passed" fail "no-such-flag"

rm -r .vscode
echo '[]' > .clangd
expect "a broken .clangd" fail "config error"
printf 'If:\n  PathMatch: .*\\.h\nCompileFlags:\n  Add: [-xc++-header]\n' > .clangd
cp good.cpp 'a"quote.cpp'
expect "a quote in a name" pass "6 files"
mkdir .vscode; echo '{ "clangd.arguments": ["--query-driver=${workspaceFolder}/x"] }' > .vscode/settings.json
expect "a variable in the arguments" fail "only VS Code knows"
echo '{ // comment' > .vscode/settings.json
expect "settings jq cannot read" fail "parse error"
rm -r .vscode; mkdir "$work/bin"
printf '#!/bin/bash\necho "I[1] Building AST"; kill -SEGV $$\n' > "$work/bin/clangd"; chmod +x "$work/bin/clangd"
PATH=$work/bin:$PATH
expect "clangd stops half way" fail "exit code 139"

exit $fail
