---
schema: 1
id: n33pl
type: next_action
title: >-
  Commit and push 1.5.2 (plugin icon), then get it published through the
  directory developer portal
status: open
confidence: tentative
provenance:
  origin: auto
  created: '2026-09-18T07:56:13.318Z'
  updated: '2026-12-30T06:54:04.231Z'
supersedes:
  - n31qe
superseded_by: null
depends_on: []
tags: []
---

Continuity IS live in the Anthropic Directory (created 2026-10-05, serving 1.5.1; seen via SearchPlugins 2026-12-30). claude-plugins-community on GitHub is not where to look for it. The listing had no logo because plugin.json had no `icon`; 1.5.2 adds ./assets/icon.png (512px). As of 2026-12-30 it is uncommitted in the working tree, tests pass. After the push: claude.ai/directory/manage > Check for new commits. If the plugin is not in that portal it came through the retired Console form: email directory@anthropic.com to have it moved before withdrawing anything. Backlog carried over: reply to Carl (v1.5.0 fix; ask WHERE HE FOUND IT; GitHub issue per c25fo); Cursor README honesty (rk25si); LinkedIn angle; Cowork q8w6; review baseline.
