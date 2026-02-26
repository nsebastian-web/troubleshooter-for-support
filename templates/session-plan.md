# Troubleshooting Session Plan
<!-- This file is auto-created at the start of every /troubleshoot session. It tracks phase progress and serves as a resume point if the session is interrupted. -->

**Session ID:** {{SESSION_ID}}
**Plugin:** {{PLUGIN_NAME}}
**Issue Title:** {{ISSUE_TITLE}}
**Started:** {{TIMESTAMP}}
**Support Member:** {{SUPPORT_MEMBER}}
**Status:** IN_PROGRESS

---

## Issue Summary
{{ISSUE_DESCRIPTION}}

## Environment
- WordPress Version: {{WP_VERSION}}
- PHP Version: {{PHP_VERSION}}
- Plugin Version: {{PLUGIN_VERSION}}
- Active Theme: {{ACTIVE_THEME}}
- Hosting Environment: {{HOSTING_ENV}}
- Site URL: {{SITE_URL}}
- Is Staging: {{IS_STAGING}}

## What Support Member Has Already Tried
{{ALREADY_TRIED}}

## WP_DEBUG Status
- Debug enabled: {{WP_DEBUG_ENABLED}}
- Logs available: {{LOGS_AVAILABLE}}
- Log file location: {{LOG_PATH}}

---

## Phase Progress

### Phase 0: Session Initialized
- [x] Session folder created
- [x] Plan file written
- **Completed:** {{PHASE_0_TIME}}

### Phase 1: Intake
- [ ] Issue description collected
- [ ] Environment details collected
- [ ] Prior troubleshooting steps recorded
- **Status:** PENDING
- **Quality Gate 1:** PENDING

### Phase 2: Parallel Analysis
- [ ] Log analysis complete → `log-analysis-results.md`
- [ ] Repo context loaded → `repo-context-results.md`
- [ ] Site testing complete → `site-test-results.md` (if applicable)
- **Status:** PENDING
- **Quality Gate 2:** PENDING

### Phase 3: Root Cause Analysis
- [ ] Code-detective analysis complete → `root-cause-analysis.md`
- **Status:** PENDING
- **Quality Gate 3:** PENDING

### Phase 4: Report Generation
- [ ] Full report generated → `report.md`
- [ ] Report shown to support member
- [ ] Report saved to `_internal/reports/`
- **Status:** PENDING
- **Quality Gate 4:** PENDING

---

## Quality Gate Log

### QG-1 (Intake Completeness)
- Result: PENDING
- Required fields present: -
- Notes: -

### QG-2 (Analysis Grounded in Data)
- Result: PENDING
- Log findings have exact matches in provided log: -
- Repo files loaded and cached: -
- Notes: -

### QG-3 (Root Cause Has Real Code References)
- Result: PENDING
- All file:line references verified in file-map: -
- Notes: -

### QG-4 (Report Complete)
- Result: PENDING
- All 7 sections present and non-empty: -
- Notes: -

---

## Key Findings (populated during session)

### Log Analysis Summary
{{LOG_ANALYSIS_SUMMARY}}

### Repo Context Summary
{{REPO_CONTEXT_SUMMARY}}

### Site Test Summary
{{SITE_TEST_SUMMARY}}

### Root Cause
{{ROOT_CAUSE}}

---

## Failure Log
<!-- QA failures and recovery actions are logged here -->
{{FAILURE_LOG}}

---

## Session Completion
- **Completed:** {{COMPLETION_TIME}}
- **Final Status:** {{FINAL_STATUS}}
- **Report saved to:** {{REPORT_PATH}}
