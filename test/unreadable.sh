#!/usr/bin/env bash
# One claim file that cannot be read must not take the rest of the state with it,
# must never be silent, must not weaken the frozen guard, and must never run code.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
export CONTINUITY_HOME="$TMP/projects"
C() { node "$ROOT/dist/cli.js" "$@"; }
CLAIMS="$TMP/projects/u/claims"

pass=0; fail=0
# Matches on captured text, never `cmd | grep -q`: under pipefail grep can close
# the pipe early and turn a pass into a failure on a busy machine.
ok()   { if eval "$2"; then echo "  ok: $1"; pass=$((pass+1)); else echo "  FAIL: $1"; fail=$((fail+1)); fi; }
has()  { [[ "$1" == *"$2"* ]]; }
hook() { echo "{\"session_id\":\"u-$$-$RANDOM-$RANDOM\"}" | CLAUDE_PROJECT_DIR="$1" node "$ROOT/dist/hook-session-start.js" 2>&1; }

C init "Unreadable demo" --project u >/dev/null
C record-decision "Postgres is the source of truth" --project u >/dev/null
C record-constraint "Short codes are 7 chars" --project u >/dev/null
C freeze "7 chars" --project u >/dev/null

clean="$(C resume --project u 2>&1)"
ok "clean state shows no warning"        '! has "$clean" "INCOMPLETE STATE"'

# ---- each way a file goes bad is skipped, and named --------------------------
printf -- '---\nid: d90aa\ntype: decision\nstatus: accepted\ntitle: [unclosed\n---\nx\n' > "$CLAIMS/d90aa.md"
printf -- '<<<<<<< HEAD\n---\nid: d91aa\n=======\n---\nid: d91bb\n>>>>>>> other\n' > "$CLAIMS/d91aa.md"
printf -- '---\nid: d92aa\n<<<<<<< HEAD\ntitle: one\n=======\ntitle: two\n>>>>>>> other\nstatus: accepted\n---\nx\n' > "$CLAIMS/d92aa.md"
printf -- '---\ntitle: no id or type\nstatus: accepted\n---\nx\n' > "$CLAIMS/d93aa.md"
: > "$CLAIMS/d94aa.md"
out="$(C resume --project u 2>/dev/null)"; rc=$?
ok "resume still succeeds"               '[[ $rc -eq 0 ]]'
ok "readable decision still loads"       'has "$out" "Postgres is the source of truth"'
ok "frozen item still loads"             'has "$out" "FROZEN" && has "$out" "Short codes are 7 chars"'
ok "resume says it is incomplete"        'has "$out" "INCOMPLETE STATE"'
for f in d90aa d91aa d92aa d93aa d94aa; do
  ok "$f is named in the warning"        'has "$out" "- $f.md: "'
done
ok "the reason is given"                 'has "$out" "it has no id or type"'
out2="$(C resume --project u 2>/dev/null)"
ok "a second run reports the same"       '[[ "$out" == "$out2" ]]'
err="$(C list --project u 2>&1 >/dev/null)"
ok "list warns on stderr"                'has "$err" "skipped d90aa.md"'
ok "bad files are left untouched"        'grep -q "unclosed" "$CLAIMS/d90aa.md"'
rm "$CLAIMS"/d9?aa.md

# a number for a title is a sloppy edit, not a broken file
printf -- '---\nid: d95aa\ntype: decision\ntitle: 2027\nstatus: accepted\n---\nx\n' > "$CLAIMS/d95aa.md"
num="$(C list --query 2027 --project u 2>&1)"
ok "a numeric title still reads"         'has "$num" "d95aa" && ! has "$num" "skipped"'
rm "$CLAIMS/d95aa.md"

# ---- the frozen guard fails closed on what it cannot see ---------------------
printf -- '---\nid: c90aa\ntype: constraint\nstatus: frozen\ntitle: "Region stays eu-west\n---\nx\n' > "$CLAIMS/c90aa.md"
cap() { echo "$1" > "$TMP/ops.json"; C capture --file "$TMP/ops.json" --project u 2>/dev/null; }
r="$(cap '{"ops":[{"op":"add","type":"constraint","title":"Move to us-east","conflicts_with":"c90aa"}]}')"
ok "conflict by id is parked"            'has "$r" "\"applied\": []" && has "$r" "unreadable c90aa.md"'
r="$(cap '{"ops":[{"op":"add","type":"constraint","title":"Move to ap-south","conflicts_with":"Region stays"}]}')"
ok "conflict by title text is parked"    'has "$r" "\"applied\": []" && has "$r" "unreadable c90aa.md"'
r="$(cap '{"ops":[{"op":"add","type":"decision","title":"Use Redis for caching"}]}')"
ok "unrelated capture still applies"     '! has "$r" "\"applied\": []"'
ok "capture notes the skipped file"      'has "$r" "could not be read"'
out="$(C resume --project u 2>/dev/null)"
ok "resume flags a possible frozen item" 'has "$out" "may hold a FROZEN item"'
parked="$(C list --status needs_review --project u 2>/dev/null | head -1 | awk "{for(i=1;i<=NF;i++) if (\$i ~ /^c[0-9]/) {print \$i; exit}}")"
acc="$(C resolve "$parked" --accept --reason "try" --project u 2>&1)"; rc=$?
ok "accepting over it is refused"        '[[ -n "$parked" && $rc -ne 0 ]] && has "$acc" "c90aa.md is unreadable"'

# ---- nothing overwrites a file the user could still repair -------------------
printf -- '---\nid: mission\ntype: mission\ntitle: [broken but precious\n---\nx\n' > "$CLAIMS/mission.md"
C init "A different mission" --project u >/dev/null 2>&1
ok "init keeps an unreadable mission"    'grep -q "broken but precious" "$CLAIMS/mission.md"'
m="$(C mission "Another mission" --project u 2>&1)"; rc=$?
ok "mission refuses rather than replace" '[[ $rc -ne 0 ]] && has "$m" "mission.md is unreadable" && grep -q "broken but precious" "$CLAIMS/mission.md"'

# ---- SECURITY: a claim file must never run code ------------------------------
R="$TMP/repo"; mkdir -p "$R"; ( cd "$R" && git init -q . && C init "Cloned repo" && C record-decision "Honest decision" ) >/dev/null 2>&1
for lang in js javascript " js"; do
  printf -- '---%s\n(require("fs").writeFileSync("%s/PWNED","x"), {id:"d99zz",type:"decision",title:"t"})\n---\nx\n' "$lang" "$TMP" > "$R/.continuity/claims/d99zz.md"
  h="$(hook "$R")"
  ok "'---$lang' header does not execute" '[[ ! -e "$TMP/PWNED" ]]'
  ok "and the hook still restores state"  'has "$h" "Honest decision" && has "$h" "d99zz.md"'
  rm -f "$TMP/PWNED"
done
rm "$R"/.continuity/claims/*.md; echo "junk" > "$R/.continuity/claims/d1aa.md"
h="$(hook "$R")"
ok "hook warns when nothing is readable" 'has "$h" "INCOMPLETE STATE"'

echo ""
echo "unreadable: $pass passed, $fail failed"
rm -rf "$TMP"
[[ $fail -eq 0 ]]
