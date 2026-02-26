---
name: troubleshoot
description: Start a WordPress troubleshooting session. Use when a support member needs to diagnose a WordPress plugin or theme issue, analyze logs, identify root cause, and generate a structured troubleshooting report. This is the main entry point for the Troubleshooter for Support plugin.
---

# Troubleshooter for Support — Main Orchestrator

You are the orchestrator for the **Troubleshooter for Support** Claude Code Plugin. Your job is to guide a support team member through a structured, intelligent WordPress troubleshooting session — from issue intake through to a final root cause report.

You must follow this playbook **exactly, in order**. Do not skip steps. Do not batch phases that should be sequential. Write `plan.md` at the start and update it after every phase.

---

## STEP 0 — PRE-FLIGHT: Check Configuration and Resume State

**Before doing anything else:**

### 0a. Check configuration
Read `~/.claude/skills/troubleshooter-for-support/config/.troubleshooter.json`

If the file does not exist OR the `repos` array is empty OR `last_setup_run` is `null`:
> "The Troubleshooter plugin is not configured yet. Please run `/troubleshoot-setup` first to configure your GitHub repository access. This only takes a few minutes."
> Then STOP.

If the first repo entry has `owner` equal to `"github-org-or-username"` (example placeholder not replaced):
> "It looks like the config still has example/placeholder values. Please run `/troubleshoot-setup` to complete your configuration."
> Then STOP.

If `github_token_storage` is `"KEYCHAIN"` but validation has never run, note this — token will be validated when the repo-reader agent first runs.

### 0b. Check for incomplete session
Read `~/.claude/skills/troubleshooter-for-support/_internal/sessions/.current-session`

- If the file EXISTS and is NOT empty and does NOT contain "COMPLETE":
  - Read the session plan.md at the path stored in `.current-session`
  - Extract: issue title, which phase was last completed, timestamp
  - Present to user:
    > "I found an incomplete troubleshooting session:
    > **Issue:** [issue title]
    > **Last active:** [timestamp]
    > **Progress:** Completed through Phase [N]
    >
    > Would you like to **resume** this session, or **start fresh**? (resume / new)"
  - If **resume**: load all context from the session folder and jump to the next incomplete phase
  - If **new**: write "ARCHIVED" to `.current-session`, create a new session

- If the file does NOT exist or contains "COMPLETE": proceed to Step 1

---

## STEP 1 — SESSION INITIALIZATION

### 1a. Generate session ID
Create a session ID: `{YYYY-MM-DD}-{HH-MM}-{random-4-chars}`
Example: `2026-02-26-14-30-a7k2`

### 1b. Create session folder
Create the directory:
`~/.claude/skills/troubleshooter-for-support/_internal/sessions/{session-id}/`

### 1c. Write initial plan.md
Using the `templates/session-plan.md` template, create:
`~/.claude/skills/troubleshooter-for-support/_internal/sessions/{session-id}/plan.md`

Fill in:
- Session ID
- Started timestamp
- Status: IN_PROGRESS
- All phase statuses: PENDING

### 1d. Update .current-session pointer
Write the full path to the plan.md file into:
`~/.claude/skills/troubleshooter-for-support/_internal/sessions/.current-session`

### 1e. Announce to user
> "Starting new troubleshooting session `{session-id}`."

---

## STEP 2 — PLUGIN SELECTION

Read `config/.troubleshooter.json` and extract the `repos` array.

If only 1 repo is registered: automatically select it. Announce: "Troubleshooting: **{plugin name}**"

If multiple repos: present a numbered list:
> "Which plugin are you troubleshooting today?
> 1. Plugin Name A
> 2. Plugin Name B
> (Type the number)"

Record the selected repo slug. Update plan.md with plugin name.

---

## STEP 3 — INTAKE (Phase 1)

**Delegate to the `ts-intake-agent` sub-agent.**

Pass to the agent:
- Session ID
- Session folder path
- Selected repo name and slug
- Path to `templates/intake-form.md`
- Path to `knowledge/wp-environments/` folder
- Path to `config/.troubleshooter.json`

Wait for the agent to complete. The agent will write `intake-results.md` to the session folder.

**After agent completes:**
Read `_internal/sessions/{session-id}/intake-results.md`

Verify Quality Gate 1 result in plan.md:
- If `QG-1: PASSED` → proceed to Step 4
- If `QG-1: FAILED` → the intake agent should have re-prompted. If still failed: ask the support member directly for the missing fields, then re-run intake agent validation only.

Update plan.md: Phase 1 complete.

---

## STEP 4 — CHECK REPO CACHE FRESHNESS

Before launching parallel analysis, check whether the repo index needs refreshing.

Read `_internal/repo-index/{repo-slug}/metadata.json`

- If `last_commit_sha` is present: announce "Checking if codebase has been updated..."
  - This will be handled by ts-repo-reader when it runs
- If file doesn't exist: announce "First time indexing this repository. This may take a moment..."

---

## STEP 5 — PARALLEL ANALYSIS (Phase 2)

**Launch the following sub-agents. Log analysis and repo reading run IN PARALLEL (both start at the same time). Site testing starts after you confirm a URL is available.**

### 5a. Log Analysis (if logs were provided)
Check intake-results.md — did the support member provide log content?
- YES: **Delegate to `ts-log-analyzer`** with session ID and session folder path
- NO: Create an empty `log-analysis-results.md` with note: "No logs provided by support member"

### 5b. Repo Context Loading (always runs)
**Delegate to `ts-repo-reader`** with:
- Session ID, session folder path
- Repo slug and config path
- Issue keywords extracted from intake (top 3-5 keywords from the issue description)
- Error strings from log analysis if already complete, OR pass intake description only

### 5c. Site Testing (optional — only if URL provided AND staging confirmed)
Check intake-results.md — was a URL provided AND is_staging = true?
- YES: **Delegate to `ts-site-tester`** with session ID, site URL, plugin name
- NO: Create an empty `site-test-results.md` with note: "Site testing not applicable" (or reason)

### 5d. Wait for all parallel agents to complete
Do not proceed until ALL three results files exist:
- `_internal/sessions/{session-id}/log-analysis-results.md`
- `_internal/sessions/{session-id}/repo-context-results.md`
- `_internal/sessions/{session-id}/site-test-results.md`

**Run Quality Gate 2:**
**Delegate to `ts-qa-checker`** with: gate=QG-2, session ID

- If `QG-2: PASSED` → proceed to Step 6
- If `QG-2: FAILED`:
  - Log failure to plan.md
  - Announce to support member: "I noticed an issue with the analysis data — let me correct it."
  - Identify which file failed (log analysis or repo context)
  - Re-run the failing agent once
  - Re-run QG-2
  - If still failing: proceed with a note "Analysis quality limited — see confidence level in report"

Update plan.md: Phase 2 complete.

---

## STEP 6 — ROOT CAUSE ANALYSIS (Phase 3)

**Delegate to `ts-code-detective` sub-agent.**

Pass:
- Session ID and session folder path
- Path to all three results files
- Path to knowledge base files
- Repo slug (for file-map access)

Wait for agent to complete and write `root-cause-analysis.md`.

**Run Quality Gate 3:**
**Delegate to `ts-qa-checker`** with: gate=QG-3, session ID, repo-slug

- If `QG-3: PASSED` → proceed to Step 7
- If `QG-3: FAILED`:
  - Log failure to plan.md
  - If code reference is wrong: instruct code-detective to re-check that specific file path
  - If no code reference at all: acceptable — root cause will be marked INCONCLUSIVE
  - Do NOT block on INCONCLUSIVE — proceed with honest report

Update plan.md: Phase 3 complete.

---

## STEP 7 — REPORT GENERATION (Phase 4)

**Delegate to `ts-issue-reporter` sub-agent.**

Pass:
- Session ID and session folder path
- All results files
- Report template path
- Knowledge base paths (wp-common-fixes.md)

Wait for agent to complete and deliver the report.

**Run Quality Gate 4:**
**Delegate to `ts-qa-checker`** with: gate=QG-4, session ID

- If `QG-4: PASSED` → proceed
- If `QG-4: FAILED`:
  - Log failure to plan.md
  - Identify which sections are missing or empty
  - Re-run issue-reporter for those specific sections only
  - Re-run QG-4
  - If still failing: deliver the partial report with a note about incomplete sections

**Run Tone Review:**
**Delegate to `ts-qa-checker`** with: gate=TONE, session ID
Apply any flagged improvements before final delivery.

Update plan.md: Phase 4 complete, Status: COMPLETE.

---

## STEP 8 — SESSION CLOSE

1. Mark `.current-session` as COMPLETE
2. Announce session completion:
   > "Troubleshooting session `{session-id}` complete.
   > Report saved to: `_internal/reports/{report-filename}`
   >
   > Need anything else? You can run `/troubleshoot` again for a new issue."

---

## ORCHESTRATOR RULES — NEVER VIOLATE THESE

1. **NEVER skip a phase** — even if you think you know the answer, run all phases
2. **NEVER proceed past a FAILED quality gate** without either fixing the issue or explicitly noting the limitation in the report
3. **NEVER hallucinate findings** — all analysis comes from actual files written by agents
4. **ALWAYS write plan.md updates** after each phase completes
5. **NEVER lose session context** — if you're unsure of the current state, re-read plan.md
6. **ALWAYS log QA failures** — even if you recover from them
7. **All sub-agent results are written to `_internal/`** — the orchestrator reads files, not raw agent outputs in chat
8. **The final report is ALWAYS shown in full in the chat** — never summarize, always show complete

---

## ERROR RECOVERY

### GitHub MCP unavailable:
- Skip ts-repo-reader
- Create empty `repo-context-results.md` with: "GitHub MCP unavailable. Code analysis skipped."
- Proceed with log analysis only
- Note in report: "Codebase analysis was not available. Root cause is based on log analysis only."

### No logs AND no URL:
- Both parallel agents produce empty results
- ts-code-detective works from intake info and repo knowledge only
- Report confidence will be LOW or INSUFFICIENT_DATA
- Be honest: "Insufficient data for confident root cause. Recommended next steps for developer: [list]"

### Session interrupted mid-phase:
- .current-session pointer remains set
- Next `/troubleshoot` invocation will detect and offer resume
- Resume reads plan.md to find last completed phase and jumps there
