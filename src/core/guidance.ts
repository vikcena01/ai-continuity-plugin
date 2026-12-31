// Rules Claude reads in more than one place (the resume projection, the MCP
// instructions, the Stop hook). They live here once so the copies cannot drift.
// skills/continuity/SKILL.md states both in prose; test/guidance.sh checks it.

/**
 * "Must not change" alone leaves a gap: a session that finds a frozen claim is
 * wrong has no instruction, and the easy outcome is to work around it quietly.
 * Raising it is always allowed; changing it stays the user's call.
 */
export const FROZEN_CHALLENGE =
  "If you find evidence that a frozen item is wrong, tell the user and explain why. " +
  "Do not work around it, and do not change it yourself.";

/**
 * A decision made "for now" and a lasting one otherwise look identical to the
 * next session. It goes in the TITLE because bodies are clipped or dropped when
 * the projection is over budget.
 */
export const PROVISIONAL =
  "If the user settles something only provisionally ('for now', 'until X'), keep that in the title " +
  "along with what would reopen it, e.g. 'Use SQLite for now; revisit when there is more than one writer'. " +
  "If they gave no condition, write 'for now' and do not invent one.";
