# Troubleshooter for Support — Claude Code Plugin

**Version:** 1.0.0
**Type:** Claude Code Plugin (bundles skills + sub-agents + WordPress knowledge base)

A complete Claude Code plugin that turns any support team member into a smart WordPress troubleshooter — without needing developer expertise. It reads the actual GitHub codebase of your plugin, analyzes logs, runs a 14-point WordPress diagnostic checklist, and produces a structured report explaining **WHY** an issue happened and **HOW** to fix it.

---

## What Is This?

This is a **Claude Code Plugin** — not a simple script or a single prompt. It is a complete, self-contained package that installs into Claude Code and provides:

- **2 slash commands** — `/troubleshoot` and `/troubleshoot-setup`
- **7 specialist sub-agents** — each focused on one part of the diagnostic process
- **A WordPress knowledge base** — 14-point checklist, 30+ error patterns, environment-specific guides
- **Session persistence** — every session writes a `plan.md` and can be resumed after a timeout
- **Full audit trail** — all findings are saved to `_internal/` for escalation and reference
- **Structural quality gates** — deterministic checks (not AI-on-AI) ensure findings are grounded in real data

Once installed, `/troubleshoot` is available in **every Claude Code session** on your machine. No project setup required.

---

## Requirements

- [Claude Code](https://claude.ai/download) installed and logged in
- A GitHub Personal Access Token with **read access** to your plugin's repository (`contents: read` scope)
- **macOS / Linux:** Bash (built-in)
- **Windows:** [Git for Windows](https://git-scm.com) (includes Git Bash)

**Optional (auto-installed during setup):**
- GitHub MCP server — for reading your plugin's GitHub repository
- Playwright MCP server — for optional live site browser testing (staging environments only)

---

## Installation

### Step 1 — Get the plugin

Download or clone this repository to any folder on your machine.

### Step 2 — Run setup

**macOS / Linux:**
```bash
cd "Troubleshooting Skills for Support"
bash scripts/setup.sh
```

**Windows — Option A (easiest): Double-click**
Double-click `scripts/setup.bat`. It will open Git Bash and run the setup automatically.

**Windows — Option B: VS Code integrated terminal**
1. Open the folder in VS Code
2. Open the terminal with `Ctrl+`` (backtick)
3. Click the dropdown arrow next to the `+` and select **Git Bash**
4. Then run:
```bash
bash scripts/setup.sh
```

**Windows — Option C: PowerShell**
```powershell
.\scripts\setup.ps1
```

> **Windows prerequisite:** Install [Git for Windows](https://git-scm.com) first. It includes Git Bash, which is required to run `.sh` scripts.

### Step 3 — What the setup wizard does

The setup wizard walks through every step interactively. No manual file editing required. It will:

1. Ask for your GitHub Personal Access Token (stored securely — never saved in plain text)
   - macOS: stored in Keychain
   - Windows: written to `~/.bash_profile` (loaded by Git Bash on startup)
   - Linux: you add it to `~/.bashrc` or `~/.zshrc`
2. Let you register one or more plugin repositories (you can add multiple)
3. Install the GitHub MCP server automatically
4. Offer to install the Playwright MCP server for live site testing
5. Run an initial index of each registered repository
6. Copy skills and agents to the correct Claude Code locations

### Step 4 — Start troubleshooting

Open any Claude Code session and type:

```
/troubleshoot
```

That's it.

---

## Usage

### `/troubleshoot` — Start a troubleshooting session

This is the main command. When you run it, the plugin will:

1. **Check for incomplete sessions** — offer to resume if one exists
2. **Ask which plugin** you're troubleshooting (from your registered repos)
3. **Run intake** — collect issue description, WordPress/PHP/plugin versions, hosting environment
4. **Ask what you've already tried** (structured checklist — optional but recommended)
5. **Analyze in parallel:**
   - Parse debug.log or plugin logs you provide
   - Read relevant sections of the GitHub codebase
   - Optionally inspect the staging site via Playwright
6. **Run quality gates** — verify all findings are grounded in real data before proceeding
7. **Identify root cause** — with specific code references from your plugin's codebase
8. **Generate a report** — shown in chat AND saved to `_internal/reports/`

### `/troubleshoot-setup` — Configure or update

Run this to:
- Add a new GitHub repository
- Update your GitHub token
- Install or reinstall MCP servers
- Re-index a repository

---

## Log Files

The plugin asks you to provide log excerpts. Do **not** paste entire log files — they are too large.

Use these commands to extract relevant sections:

```bash
# Last 300 lines of WordPress debug.log:
tail -300 /path/to/wp-content/debug.log

# Errors from today only:
grep "$(date +'%d-%b-%Y')" /path/to/wp-content/debug.log

# All PHP Fatal errors:
grep "PHP Fatal error" /path/to/wp-content/debug.log
```

If WP_DEBUG is not enabled on the site, the plugin will guide you through enabling it safely:
```php
// Add to wp-config.php (before "That's all, stop editing!"):
define( 'WP_DEBUG', true );
define( 'WP_DEBUG_LOG', true );
define( 'WP_DEBUG_DISPLAY', false ); // Hides errors from site visitors
```

---

## Live Site Testing (Playwright)

The plugin can optionally launch a browser to inspect the site directly. **Important guidelines:**

- Only use this on **staging or test environments**, not live customer sites
- Obtain customer permission before running automated testing on their site
- CloudFlare, WAFs, and other security tools may block automated browsers
- The plugin will automatically detect and handle auth walls

---

## Report Output

Every troubleshooting session produces a structured report:

```
# Troubleshooting Report — [Issue Title]
Session ID | Date | Support Member

## Issue Summary
## Environment Details
## What Was Investigated (checklist)
## Root Cause — WHY This Is Happening
  - Code Reference: file:line
  - Trigger Condition
  - Impact
## Recommended Fix
  - Immediate Fix (support team can do)
  - Permanent Fix (requires developer)
## What Support Member Had Already Tried
## Escalation Recommendation
## Evidence (log excerpts + code snippets)
```

Reports are saved to `_internal/reports/` with a timestamp and session ID. Copy the report content into your ticket system (FreshDesk, HelpScout, Zendesk, etc.) to document the investigation.

---

## Session Resume

If a troubleshooting session is interrupted (timeout, connection drop, etc.), the next time you run `/troubleshoot`, the plugin will detect the incomplete session and ask:

```
I found an incomplete session: "backup-failing-on-migration" (started today at 14:30).
Resume it, or start fresh?
```

All phase progress is saved to `_internal/sessions/` so nothing is lost.

---

## Security

- **GitHub token** is stored in macOS Keychain (not in any file)
- **`config/.troubleshooter.json`** contains only metadata (no tokens)
- **`_internal/`** is gitignored — session data, reports, and logs never get committed
- **Customer log data** should be sanitized before sharing (remove passwords, API keys from logs)

---

## Updating the Token

GitHub Personal Access Tokens expire (default: 90 days). When yours expires:

```
/troubleshoot-setup
```

Select "Update GitHub token" and follow the prompts.

**Recommended:** Set a calendar reminder every 80 days to refresh your token.

---

## Updating the Plugin

To update to a newer version:

```bash
# Pull the latest version and re-run setup
./scripts/setup.sh --update
```

This re-copies skills and agents to Claude Code without losing your configuration.

---

## Uninstalling

```bash
./scripts/uninstall.sh
```

This removes all skills, agents, and MCP configurations added by this plugin. Your `_internal/` folder (reports, session logs) is preserved unless you confirm deletion.

---

## Supported Environments

The plugin has environment-aware checklists for:
- Standard WordPress (cPanel/shared hosting)
- WP Engine
- Kinsta
- Pantheon
- Local by Flywheel
- Multisite installations
- Docker / custom server

---

## File Structure

```
Troubleshooter for Support/
├── SKILL.md                           # Root plugin manifest
├── README.md                          # This file
├── skills/
│   ├── troubleshoot/SKILL.md          # /troubleshoot command
│   └── troubleshoot-setup/SKILL.md    # /troubleshoot-setup command
├── agents/                            # Sub-agent source files
│   ├── ts-intake-agent.md
│   ├── ts-repo-reader.md
│   ├── ts-log-analyzer.md
│   ├── ts-site-tester.md
│   ├── ts-code-detective.md
│   ├── ts-qa-checker.md
│   └── ts-issue-reporter.md
├── knowledge/                         # WordPress troubleshooting intelligence
│   ├── wp-troubleshooting-checklist.md
│   ├── wp-error-patterns.md
│   ├── wp-log-formats.md
│   ├── wp-common-fixes.md
│   └── wp-environments/
│       ├── standard.md
│       ├── wp-engine.md
│       ├── kinsta.md
│       └── multisite.md
├── templates/
│   ├── session-plan.md
│   ├── intake-form.md
│   └── report-output.md
├── _internal/                         # Runtime data (gitignored)
│   ├── sessions/
│   ├── repo-index/
│   └── reports/
├── config/
│   ├── .troubleshooter.json           # Your config (gitignored)
│   └── .troubleshooter.example.json   # Example config (safe to share)
└── scripts/
    ├── setup.sh
    ├── install.sh
    ├── uninstall.sh
    └── validate-config.sh
```

---

## Getting Help

If the plugin is not working correctly:
1. Run `./scripts/validate-config.sh` to check the installation
2. Check that Claude Code is up to date: `claude --version`
3. Re-run setup: `/troubleshoot-setup`
