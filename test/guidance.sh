#!/usr/bin/env bash
# The rules Claude is given are product behaviour. Two gaps were found by readers:
# nothing said what to do when a frozen claim looks WRONG, and "for now" was lost
# when a provisional decision was saved. Each rule must reach every place Claude
# reads from, and must survive the budget.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
export CONTINUITY_HOME="$TMP/projects"
C() { node "$ROOT/dist/cli.js" "$@"; }

pass=0; fail=0
# Matches on captured text, never `cmd | grep -q`: under pipefail grep can close
# the pipe early and turn a pass into a failure on a busy machine.
ok()  { if eval "$2"; then echo "  ok: $1"; pass=$((pass+1)); else echo "  FAIL: $1"; fail=$((fail+1)); fi; }
has() { [[ "$1" == *"$2"* ]]; }
flat() { tr '\n' ' ' | tr -s ' '; }

WRONG="evidence that a frozen item is wrong"
NOWORK="Do not work around it"
FORNOW="keep that in the title"

# ---- a frozen item that looks wrong -------------------------------------------
C init "Guidance demo" --project g >/dev/null
C record-decision "Postgres is the source of truth" --project g >/dev/null
none="$(C resume --project g)"
ok "no frozen items, no extra line"         '! has "$none" "$WRONG"'

C record-constraint "Short codes are 7 chars" --project g >/dev/null
C freeze "7 chars" --project g >/dev/null
out="$(C resume --project g)"
ok "resume says to raise a wrong frozen item" 'has "$out" "$WRONG" && has "$out" "$NOWORK"'
section="${out#*FROZEN — MUST NOT change}"; section="${section%%$'\n'## *}"
ok "it sits inside the frozen section"      'has "$section" "7 chars" && has "$section" "$WRONG"'
tight="$(CONTINUITY_RESUME_BYTES=200 C resume --project g)"
ok "it survives the tightest budget"        'has "$tight" "$WRONG"'

mkdir -p "$TMP/repo" && cp -R "$TMP/projects/g" "$TMP/repo/.continuity"
start="$(echo "{\"session_id\":\"g-$$-$RANDOM\"}" | CLAUDE_PROJECT_DIR="$TMP/repo" node "$ROOT/dist/hook-session-start.js" 2>&1)"
ok "the session-start hook carries it"      'has "$start" "$WRONG"'

# ---- "for now" -----------------------------------------------------------------
stop="$(echo "{\"session_id\":\"g-$$-$RANDOM\"}" | node "$ROOT/dist/hook-stop-capture.js" 2>&1)"
ok "the capture check covers 'for now'"     'has "$stop" "$FORNOW" && has "$stop" "do not invent one"'
ok "it still defaults to capturing nothing" 'has "$stop" "Default to capturing NOTHING"'

C record-decision "Use SQLite for now; revisit when there is more than one writer" --body "$(printf 'long %.0s' {1..200})" --project g >/dev/null
tight="$(CONTINUITY_RESUME_BYTES=200 C resume --project g)"
ok "a provisional title is never trimmed"   'has "$tight" "Use SQLite for now; revisit when there is more than one writer"'

# ---- over MCP, plus making a provisional decision permanent ---------------------
mcp="$(node - "$ROOT/dist/mcp.js" <<'JS' 2>&1
const { spawn } = require("child_process");
const p = spawn("node", [process.argv[2]], { stdio: ["pipe", "pipe", "inherit"] });
const send = (m) => p.stdin.write(JSON.stringify({ jsonrpc: "2.0", ...m }) + "\n");
const call = (id, name, args) => send({ id, method: "tools/call", params: { name, arguments: args } });
let buf = "";
p.stdout.on("data", (d) => {
  buf += d;
  for (let i; (i = buf.indexOf("\n")) >= 0; buf = buf.slice(i + 1)) {
    const m = JSON.parse(buf.slice(0, i));
    if (m.id === 1) {
      console.log("INSTRUCTIONS " + m.result.instructions);
      send({ method: "notifications/initialized" });
      call(2, "capture", { project: "g", ops: [{ op: "supersede", old: "SQLite for now", title: "Use SQLite", reason: "one writer is permanent", confidence: "confirmed" }] });
    } else if (m.id === 2) call(3, "resume_context", { project: "g" });
    else if (m.id === 3) { console.log("RESUME " + m.result.content[0].text); p.kill(); }
  }
});
send({ id: 1, method: "initialize", params: { protocolVersion: "2025-06-18", capabilities: {}, clientInfo: { name: "t", version: "0" } } });
setTimeout(() => { console.log("TIMEOUT"); p.kill(); process.exit(1); }, 20000).unref();
JS
)"
instr="${mcp%%RESUME *}"; after="${mcp#*RESUME }"
ok "MCP instructions carry both rules"      'has "$instr" "$WRONG" && has "$instr" "$FORNOW"'
ok "resume_context carries the frozen rule" 'has "$after" "$WRONG"'
ok "a stopgap can be made permanent"        'has "$after" "] Use SQLite " && has "$after" "one writer is permanent"'

# ---- the skill states both in its own words --------------------------------------
skill="$(flat < "$ROOT/skills/continuity/SKILL.md")"
ok "the skill covers a wrong frozen item"   'has "$skill" "evidence that one is wrong, tell the user" && has "$skill" "$NOWORK"'
ok "the skill covers 'for now'"             'has "$skill" "\"for now\"" && has "$skill" "do not invent one"'

rm -rf "$TMP"
echo
echo "guidance: $pass passed, $fail failed"
[[ "$fail" -eq 0 ]]
