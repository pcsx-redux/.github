#!/bin/bash
# Runs the script inside dup-check.yml on small made-up pull requests.
# Needs git, node, python3 with PyYAML. JSCPD overrides the scanner command.
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
JSCPD=${JSCPD:-npx -y jscpd@4.3.0}
fail=0

python3 - "$here/.github/workflows/dup-check.yml" > "$work/check.py" <<'PY'
import sys, yaml
steps = yaml.safe_load(open(sys.argv[1]))["jobs"]["dup-check"]["steps"]
run = next(s["run"] for s in steps if "<<'PY'" in s.get("run", ""))
print(run.split("<<'PY'\n")[1].split("\nPY\n")[0])
PY

block() { # block <seed> <lines>: code that no other seed produces
    python3 - "$1" "$2" <<'PY'
import random, sys
r = random.Random(int(sys.argv[1]))
ops = "+ - * / % & | ^".split()
for i in range(int(sys.argv[2])):
    kind = r.randrange(3)
    a, b, c = (f"v{r.randrange(10**6)}" for _ in range(3))
    print([f"    {a} = {b} {r.choice(ops)} {c} {r.choice(ops)} {r.randrange(9999)};",
           f"    if ({a} < {b}[{r.randrange(99)}]) {c}({a}, {r.randrange(99)});",
           f"    while ({a}--) {b} {r.choice(ops)}= {c};"][kind])
PY
}

git init -q "$work/repo"; cd "$work/repo"
git config user.name test; git config user.email test@example.com
git config commit.gpgsign false
{ block 1 40; block 2 40; block 3 40; } > a.cpp
{ block 4 40; block 2 40; } > b.cpp
block 5 60 > c.cpp
save() { git add -A; git commit -q --allow-empty -m "$1"; }
save base; base=$(git rev-parse HEAD)

expect() { # expect <case> <new> <same edit in both>
    save "$1"
    rm -rf "$work/pr"; mkdir -p "$work/pr/head" "$work/pr/base"
    git archive HEAD | tar x -C "$work/pr/head"
    git archive "$base" | tar x -C "$work/pr/base"
    git -c core.quotePath=false diff -U0 --no-color "$base" HEAD > "$work/pr/pr.diff"
    (cd "$work/pr"; python3 ../check.py head base pr.diff c.md $JSCPD --min-tokens 70 > log)
    n=$(grep -c '^| new' "$work/pr/c.md" || true); e=$(grep -c '^| same' "$work/pr/c.md" || true)
    if [ "$n $e" = "$2 $3" ]; then echo "ok    $1"
    else echo "FAIL  $1: new $n, same edit $e, wanted $2 and $3"; cat "$work/pr/log"; fail=1; fi
    git reset -q --hard "$base"
}

expect "nothing changed" 0 0
sed -n 5,35p c.cpp > d.cpp;                                   expect "block copied to a new file" 1 0
sed -n 5,35p c.cpp >> b.cpp;                                  expect "block copied to an old file" 1 0
sed -i '60s/$/ x = 1;/' a.cpp; sed -i '60s/$/ x = 1;/' b.cpp; expect "same edit in both copies" 0 1
sed -i '60s/$/ x = 1;/' a.cpp;                                expect "edit in one copy" 0 0
sed -i '1s/^/x = 1;\n\n/' a.cpp;                              expect "old copies shifted" 0 0
git mv b.cpp e.cpp;                                           expect "file renamed" 0 0
git mv b.cpp e.cpp; sed -i '3s/$/ x = 1;/' e.cpp;             expect "file renamed with an edit" 0 0
sed -n 30,90p a.cpp > f.cpp; sed -i 30,90d a.cpp;             expect "block moved to a new file" 0 0
sed -n 5,35p c.cpp > "my file.cpp";                           expect "copy in a file with a space" 1 0
sed -n 5,35p c.cpp > é.cpp;                                   expect "copy in a file with an accent" 1 0
sed -n 5,35p c.cpp | sed 's/, /,/g; s/;/ ;/g' > d.cpp;        expect "copy with other spacing" 1 0
git mv b.cpp e.cpp; sed -i '60s/$/ x = 1;/' a.cpp;            expect "one copy renamed, the other edited" 0 0
sed -n 5,35p c.cpp > $'b\n::error::no\n.cpp'
sed -n 5,35p c.cpp > d.cpp;                                   expect "copy beside a hostile file name" 2 0
if grep -q '^::error' "$work/pr/log"; then echo "FAIL  a file name wrote a workflow command"; fail=1; fi
sed -i '41s/^/ x = 1;\n/' a.cpp b.cpp;                          expect "same line added at the top of both copies" 0 1
exit $fail
