# Changelog

Every release so far keeps **claim-file schema 1**, so state written by any
version reads in every other. See [The claim format](README.md#the-claim-format-a-contract)
for the stability promise.

## v1.5.4 — 2026-12-31

Two gaps in what Claude is told, both raised by readers' questions.

**Claude now speaks up when a frozen item looks wrong.** It was told never to change
or contradict one, but not what to do on finding evidence against it, so it could
work around the problem without a word. It is now told to say so and explain why.
Changing a frozen item is still your call. The rule sits directly under the frozen
list in the resume context, and in the skill and the MCP instructions.

**"For now" is no longer lost.** A decision made provisionally was saved like a
lasting one. Capture now keeps "for now", and whatever would reopen the decision, in
the title, the one part of a claim that is never trimmed from the resume context.

Both are instructions, so Claude can still miss a case. The claim format and the
tools are unchanged.

## v1.5.3 — 2026-12-30

**Security fix: a claim file could run code.** The frontmatter parser accepts a
`---js` header and evaluates it as JavaScript. Claim files travel with a cloned
repo and the SessionStart hook reads them, so opening an untrusted repo with the
plugin installed could run its code before you typed anything. Only a plain `---`
header is accepted now, and the JavaScript engine is disabled. Affects 1.5.2 and
earlier: please upgrade.

**One unreadable claim file no longer hides all the others.** A bad hand edit or a
leftover merge conflict made `resume` crash and the SessionStart hook fail, so the
session began with no decisions and no frozen items. The bad file is now skipped,
everything else loads, and the resume context opens with a warning naming the file
and the reason. Skipping does not weaken anything:

- A capture whose declared conflict might be with an unreadable frozen claim is
  parked for review, not applied.
- New claims never overwrite an unreadable file, including the mission.
- A claim from a newer schema is still refused outright, as before.

**Dependency updates.** `js-yaml` 3.15.3 fixes a denial of service: a crafted
claim file could make the parser very slow, which matters if you open a repo
whose `.continuity/` you did not write. The MCP SDK moves to 1.32.3; its open
advisories concern HTTP transports, OAuth and experimental tasks, none of which
this stdio server uses.

The four read-only tools now state `destructiveHint: false` explicitly instead of
leaving it out.

Still open: `zod` 3 has an advisory that is only fixed in zod 4, a major upgrade.

## v1.5.2 — 2026-12-30

**The directory listing had no logo.** `plugin.json` never declared an `icon`,
so there was nothing for the directory to show. It now points at a 512×512 PNG
render of the existing icon. No behaviour changes.

## v1.5.1 — 2026-09-18

**The skill contradicted the hook.** `SKILL.md` still said *"err toward capturing
rather than skipping"* — the guidance from 1.0 — while the Stop hook and the MCP
server had said *"default to capturing NOTHING"* since 1.2.0. The skill is what a
model reads, so any client loading it was being told the opposite of the shipped
policy, which is precisely the over-capture that 1.2.0 fixed.

It now matches: the conservative default, the framing and standing-instruction
categories, the rule that discussion is not decision, and the tools added since
1.0 (`record_mission`, `resolve_claim`, `search_claims`). The test suite now
asserts the skill and the hook agree, so they cannot drift apart again silently.

Found because a third-party directory published the skill body where it could be
read side by side with the hook.

## v1.5.0 — 2026-09-18

**Security fix: the frozen guard failed open on an ambiguous reference.** A
capture op declaring `conflicts_with` resolved the reference with a helper that
returns nothing when a substring matches more than one claim — so the guard was
skipped entirely and a claim contradicting a **frozen** one applied silently,
with nothing parked and no note. The guard now resolves every candidate and parks
if any of them is frozen, naming each candidate id. Freezing is the one human act
in the model, so a guard that an imprecise reference can bypass is not a guard.

Reported by Carl Sowers (EuphoricDoom), who reproduced it independently against
v1.4 without modifying the repository.

Also fixed, from the same report: **provenance could be silently empty.** A
supersession or rejection submitted without a reason was accepted, producing
`because:` with nothing after it and a guardrail that cannot explain itself. Both
are now refused with an explanatory note. The reason is the thing that stops a
decision being re-litigated, so recording a hollow one is worse than recording
nothing.

## v1.4.0 — 2026-09-03

**`search_claims`** — the claim set is now reachable directly, not only through
the resume projection. The projection is budgeted, so under a tight budget bodies
are dropped and open questions omitted; and it never shows superseded, rejected
or resolved claims at all, which are exactly the ones worth checking before
re-proposing something. Searches id, title **and** body, because a claim is often
remembered by a detail in its reasoning. `continuity list` gained the same
`--query` / `--type` / `--status` / `--limit` filters, so both surfaces agree.

Also disclosed rather than changed: **the individual `record_*` tools bypass the
reconciler**, so they neither de-duplicate nor park conflicts with frozen claims —
calling `record_decision` twice with the same title creates two claims, where
`capture` would skip it. That was true since 1.0 and undocumented. Their
descriptions now say so, and explain how `title` and `body` divide the work:
`title` survives every projection, `body` may be trimmed, so anything that must
reach a future session belongs in the title.

## v1.3.0 — 2026-09-03

**`record_mission`** closes the one gap in the tool surface. The mission is the
first line of every resume context, and it previously had no route from MCP:
`create_project` accepted one at creation only, which doesn't help in repo mode
or when a mission changes. Available as the `record_mission` tool and
`continuity mission`.

Replacing a mission **supersedes** rather than amending in place — a strategic
pivot is exactly what gets asked about later, so the predecessor and reason are
kept. A replace without a reason is refused; identical text is a no-op.

Fixed:

- **`create_project` was not idempotent despite advertising it.** `init` recorded
  a mission unconditionally, so repeated calls left duplicate mission claims —
  invisible in the projection, which takes the first live mission, so they
  accumulated silently. Annotations are now asserted behaviourally in tests.
- **`why` didn't say what it returns.** Its description now covers all four
  cases: a claim with lineage, one that replaced nothing (which says so
  explicitly, so a blank answer always means the lookup failed), a resolved
  claim's closing reason, and an ambiguous match returning candidates rather
  than guessing.

## v1.2.0 — 2026-09-03

Fixes both capture defects found by auditing the tool's own history — 89 real
user turns checked against 119 claims.

- **Framing statements were dropped entirely.** The capture prompt enumerated
  only decisions, constraints, rejections and next steps, so statements setting
  strategy or authority matched nothing. "The state engine is the moat" had been
  said plainly and captured nowhere for a month. Framing and standing
  instructions are now named explicitly, with standing instructions routed to
  **constraint** rather than question — a question reads as an open topic, not a
  rule.
- **Direction churned.** Superseding a `next_action` spawned a fresh claim per
  revision: 30 of 119 claims were direction, 29 of them superseded. Direction now
  amends in place, keeping its id. Git still holds every previous version, so the
  log stays append-only; what's dropped is a separate *claim* per revision.
  Scoped to `next_action` — decisions still supersede with full lineage.

## v1.1.1 — 2026-09-03

Tool definitions rewritten for agent consumption: titles, annotations
(`readOnlyHint` / `destructiveHint` / `idempotentHint` / `openWorldHint`), and a
description on **every** parameter including nested `capture` ops — 25% → 100%
coverage. Descriptions now disclose persistence semantics and side effects.

`resolve_claim` is the only tool marked destructive, because accepting a claim
parked against a frozen one can override an invariant the user deliberately
locked. Everything else is append-only, so marking it destructive would train
clients to ignore the hint.

## v1.1.0 — 2026-09-03

**`continuity review`** — a semantic diff of what autonomous capture wrote: which
claims appeared, changed status, were superseded or edited by hand, each with its
reason. Capture has no approval gate by design, and the stated safeguard was that
you review the history afterwards; this turns that from an implied habit into one
command. Hand edits are caught as well as tool writes.

- **Resume budget.** The projection is injected into every session before you
  type anything, and had grown to 41KB across 49 claims. Now tiered and capped,
  landing at 12.2KB with every claim still listed. Degradation is always
  disclosed; the mission, milestone, direction, frozen claims and parked
  conflicts are never dropped.
- **Schema versioning.** Each claim carries its version; absent means 1. A claim
  from a *newer* build is refused by filename rather than half-parsed.
  `continuity migrate` makes the version explicit on disk.
- **CI** on Node 20 and 22, including a gate that rebuilds the bundle and fails
  if committed `dist/` differs from `src/`.
- **Entry points** — `main`, `exports`, `index.js` and a `continuity-mcp` binary,
  so the server starts under any launcher rather than only from an absolute path.

## v1.0.0 — 2026-08-26

First public release.

- **Deterministic resume projection** with no model in the read path, so the same
  state always produces the same context.
- **Typed claims** with a status lifecycle, stored one per plain-markdown file,
  with git as the append-only event log. Nothing is ever deleted: superseding
  archives the predecessor along with the reason it was replaced.
- **Autonomous capture** driven by a Stop hook, run through a reconciler that
  de-duplicates, preserves lineage, and parks anything contradicting a frozen
  claim for human review rather than applying it.
- **`resolve`** — one verb to close a parked conflict or a settled risk, with a
  mandatory reason.
- **Collision-safe ids** so two people capturing on separate clones merge
  cleanly, **self-activation** on `git clone`, and a warning when captured
  commits are unpushed.

MIT licensed.
