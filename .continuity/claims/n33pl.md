---
schema: 1
id: n33pl
type: next_action
title: >-
  Email directory@anthropic.com: why was the latest update refused, and please
  move Continuity into the developer portal
status: open
confidence: confirmed
provenance:
  origin: auto
  created: '2026-09-18T07:56:13.318Z'
  updated: '2026-12-30T06:58:22.513Z'
supersedes:
  - n31qe
superseded_by: null
depends_on: []
tags: []
---

Console, 2026-12-30: status Published, but 'Your latest update wasn't approved, so an earlier version stays live' and no Withdraw button; claude.ai/directory/manage shows 0 submissions. So: email, do NOT submit it again. No reason is given. Every commit on origin/main after v1.5.1 (the live version) touches only .continuity/, so the refused update is probably a notes-only commit. Things the directory docs list as reviewer holds that this repo has: dist/mcp.js 912 KB (limit 256 KiB), package.json beside package-lock.json, hooks and MCP server running node files, image paths in backticks in README/CHANGELOG. None confirmed as the cause. Never commit .DS_Store: the directory blocks it. After the move: the user wants auto-publish ON (Settings > Publish new versions automatically, tracked branch main; the user flips it, Claude cannot click on claude.ai). 1.5.2 (plugin icon) is uncommitted as of 2026-12-30, tests pass. Backlog carried over: reply to Carl (v1.5.0 fix; ask WHERE HE FOUND IT; GitHub issue per c25fo); Cursor README honesty (rk25si); LinkedIn angle; Cowork q8w6; review baseline.
