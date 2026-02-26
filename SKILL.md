---
name: troubleshooter-for-support
description: WordPress troubleshooting plugin for support teams. Provides /troubleshoot and /troubleshoot-setup commands. Use /troubleshoot to start a troubleshooting session for a WordPress plugin or theme issue. Use /troubleshoot-setup for first-time configuration or to update settings.
user-invocable: false
---

# Troubleshooter for Support — Plugin Manifest

**Version:** 1.0.0
**Type:** Claude Code Plugin

This is the root manifest for the Troubleshooter for Support plugin. It is not directly invoked.

## Included Skills
- `/troubleshoot` — Main troubleshooting session orchestrator
- `/troubleshoot-setup` — Configuration wizard

## Included Sub-Agents (installed to ~/.claude/agents/)
- `ts-intake-agent` — Issue intake specialist
- `ts-repo-reader` — GitHub codebase reader
- `ts-log-analyzer` — Log parsing and analysis specialist
- `ts-site-tester` — Playwright browser testing specialist
- `ts-code-detective` — Root cause analysis specialist
- `ts-qa-checker` — Quality gate enforcer
- `ts-issue-reporter` — Report generation specialist

## Knowledge Base
- WordPress 14-point troubleshooting checklist
- 37+ error pattern library
- Log format reference (WordPress, WooCommerce, plugin-specific)
- Common fix patterns library
- Environment-specific guides (Standard, WP Engine, Kinsta, Multisite)

## Quick Start
1. Run `/troubleshoot-setup` to configure GitHub access
2. Run `/troubleshoot` to start troubleshooting

## Plugin Base Path
`~/.claude/skills/troubleshooter-for-support/`
