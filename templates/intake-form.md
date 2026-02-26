# Intake Form — Troubleshooter for Support

<!-- This template is used by the ts-intake-agent to collect structured information from the support member. -->

---

## Part 1: Plugin Selection

Which plugin are you troubleshooting? (Select from registered repositories)

---

## Part 2: Issue Description

**1. What is the issue?**
Describe what is happening vs. what should be happening. Be as specific as possible.

**2. When did it start?**
- Approximately when did this issue first appear?
- Was there any change made before it started? (update, new plugin, server change, etc.)

**3. Can you reproduce it?**
- Is this reproducible every time, or intermittent?
- Steps to reproduce: (1. Go to... 2. Click... 3. See error...)

**4. What error message or behavior do you see?**
(Paste any error messages verbatim)

---

## Part 3: Environment Details

**5. WordPress Version:**
(Check: Dashboard > Updates, or look at the bottom of any WP admin page)

**6. PHP Version:**
(Check: Dashboard > Tools > Site Health > Info > Server > PHP Version)

**7. Plugin Version:**
(Check: Plugins > Installed Plugins)

**8. Active Theme:**
(Name and version)

**9. Hosting Environment:**
Select one:
- [ ] Standard shared hosting (cPanel, Hostinger, Bluehost, SiteGround, etc.)
- [ ] WP Engine
- [ ] Kinsta
- [ ] Pantheon
- [ ] Local by Flywheel (local development)
- [ ] Docker or custom server
- [ ] WordPress Multisite
- [ ] Other: ___________

**10. Site URL:**
(Staging or live — see note below)

**11. Is this a staging/test environment or the live customer site?**
- [ ] Staging / Test environment
- [ ] Live customer site (Playwright testing NOT recommended)

---

## Part 4: Debug Information

**12. Is WP_DEBUG currently enabled?**
- [ ] Yes — debug.log is available
- [ ] No — not currently enabled
- [ ] Unknown

If Yes: Please paste the relevant section of your debug.log (last 300 lines or lines matching the issue date). Use:
```bash
tail -300 /path/to/wp-content/debug.log
```

If No: Would you like instructions to enable it safely? (Recommended for better diagnosis)

**13. Any other logs available?**
(Plugin-specific logs, server error logs, hosting control panel logs)

---

## Part 5: Prior Troubleshooting (Optional — but very helpful)

**14. What have you already tried?** (Check all that apply)

- [ ] Deactivated ALL plugins and tested (issue persisted / resolved)
- [ ] Deactivated other plugins one by one to check for conflicts
- [ ] Switched to a default WordPress theme (Twenty Twenty-Four)
- [ ] Cleared all caches (browser, WordPress plugin cache, server cache)
- [ ] Enabled WP_DEBUG and checked debug.log
- [ ] Checked WordPress Site Health (Dashboard > Tools > Site Health)
- [ ] Tested on a staging or clean environment
- [ ] Reinstalled the plugin
- [ ] Updated WordPress core
- [ ] Updated PHP version
- [ ] Contacted hosting provider
- [ ] Checked the plugin's documentation / changelog
- [ ] Other: ___________

**15. What was the result of each step you tried?**
(Brief notes on what happened)

---

## Part 6: Customer Context (Optional)

**16. Ticket ID / Reference:**
(Your helpdesk ticket number for this customer)

**17. Customer Impact:**
- [ ] Site completely down / broken
- [ ] Feature not working but site accessible
- [ ] Data loss or corruption concern
- [ ] Performance issue
- [ ] Error messages showing to visitors
- [ ] Admin-only issue

**18. Urgency:**
- [ ] Critical (site down / data at risk)
- [ ] High (major feature broken)
- [ ] Medium (partial functionality affected)
- [ ] Low (minor issue or cosmetic)
