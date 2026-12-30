---
schema: 1
id: n33pl
type: next_action
title: >-
  Email directory@anthropic.com to move Continuity into the developer portal,
  then turn on auto-publish and release 1.5.2
status: open
confidence: confirmed
provenance:
  origin: auto
  created: '2026-09-18T07:56:13.318Z'
  updated: '2026-12-30T06:56:41.406Z'
supersedes:
  - n31qe
superseded_by: null
depends_on: []
tags: []
---

Checked 2026-12-30: claude.ai/directory/manage shows 0 submissions on the user's account, though the plugin is live in the Anthropic Directory (1.5.1, listed since 2026-10-05). It came through the retired Console form, so there is no auto-publish switch until Anthropic moves it. Do NOT withdraw or submit it again. The user wants auto-publish ON once it is moved (Settings > Publish new versions automatically; tracked branch main); Claude cannot click on claude.ai, so the user flips it. 1.5.2 adds the missing `icon` in plugin.json (assets/icon.png), tests pass, uncommitted as of 2026-12-30. Backlog carried over: reply to Carl (v1.5.0 fix; ask WHERE HE FOUND IT; GitHub issue per c25fo); Cursor README honesty (rk25si); LinkedIn angle; Cowork q8w6; review baseline.
