# WordPress Troubleshooting Master Checklist

**Plugin:** Troubleshooter for Support
**Version:** 1.0
**Purpose:** Authoritative 14-point checklist for every WordPress support session. Work through checkpoints in order unless a specific symptom directs you to a later item first.

---

## How to Use This Checklist

**Read before every session:**

1. Start at Checkpoint 1 and work downward unless the user's symptom is an obvious match for a later item (e.g., a reported 500 error on admin-ajax.php → jump to Checkpoint 12, then return to the top).
2. Mark each item PASS, FAIL, or SKIP (not applicable to this environment).
3. When an item FAILs, follow the "If it fails" steps before moving on. Many issues resolve at a single checkpoint.
4. If you reach Checkpoint 14 with no FAIL found and the problem persists, escalate to a developer — the issue is likely custom code or a server-level anomaly outside plugin scope.
5. Do not skip Checkpoints 4 (debug log) or 5 (plugin conflict) unless the user explicitly states they have already completed them and provides results.

**Environment tags used in this document:**
- `[SHARED]` — applies to shared hosting (cPanel, Plesk, SiteGround, Bluehost, etc.)
- `[VPS/DEDI]` — applies to VPS and dedicated servers
- `[MANAGED]` — applies to managed WordPress hosts (WP Engine, Kinsta, Flywheel, Pressable)
- `[LOCAL]` — applies to local dev environments (LocalWP, WAMP, XAMPP, Laragon, DevKinsta)
- `[ALL]` — applies universally

**Escalate to a developer when:**
- A FAIL at any checkpoint involves custom code (custom plugin, child theme functions.php, custom REST endpoint).
- Database corruption is confirmed (Checkpoint 7).
- File permission issues persist after server-level correction (Checkpoint 9).
- The error only occurs under specific user roles or data conditions that cannot be reproduced generically.
- Three or more consecutive checkpoints FAIL — the environment itself may be misconfigured.

---

## Error-to-Checkpoint Quick Reference

| Symptom | Start At |
|---|---|
| White Screen of Death (WSOD) | CP4, then CP5 |
| Fatal error in browser | CP1, CP2, CP3, CP4 |
| 500 Internal Server Error | CP4, CP8, CP11 |
| 503 Service Unavailable | CP8, CP7 |
| Database connection error | CP7 |
| Slow site / timeout | CP8, CP14 |
| Plugin feature not working | CP3, CP5, CP12 |
| Admin dashboard inaccessible | CP4, CP5, CP7 |
| Images/styles not loading | CP11, CP10 |
| REST API calls failing | CP12 |
| JavaScript broken on frontend | CP13, CP5 |
| Backup job failing | CP8, CP9, CP14 |
| Redirect loop | CP11, CP10 |
| Broken permalinks / 404 on posts | CP11 |

---

## Checkpoint 1: WordPress Version Compatibility Check

**Why this matters:** Plugins and themes declare a `Requires at least` and `Tested up to` version in their headers. Running WordPress outside these bounds is a leading cause of unexpected errors, broken admin screens, and REST API regressions. WordPress also periodically removes deprecated functions that old plugins rely on.

**Applies to:** `[ALL]`

### How to Check

**In WP Admin:**
1. Go to **Dashboard > Updates**. The current WP version is displayed at the top.
2. Compare against the plugin/theme's `Tested up to` field on WordPress.org or in the plugin header (`readme.txt`).

**Via WP-CLI:**
```bash
wp core version
wp plugin list --fields=name,version,requires_wp
```

**Via file system:**
- Open `wp-includes/version.php` — `$wp_version` is on line 16.

**Via debug.log:**
- Look for deprecation notices referencing `since X.X.X` — these indicate WP version mismatch.

### Pass Criteria
- WordPress version is within the plugin's `Requires at least` ... `Tested up to` range.
- No deprecation notices in the debug log referencing removed functions.

### Fail Criteria
- WordPress is older than the plugin's `Requires at least` value.
- WordPress is newer than `Tested up to` AND errors are present.
- The debug log shows `deprecated function` calls that align with WP version changes.

### If It Fails
1. **WP too old:** Advise the user to update WordPress. Confirm their host supports the target PHP version before updating.
2. **WP too new / untested:** Check the plugin's changelog or GitHub for a compatibility update. Check WordPress.org support forums for reports of the same issue. Recommend the user temporarily roll back WP (if possible via a backup) or wait for a plugin update.
3. **Deprecated notices only:** Log them as low-priority; they will not cause immediate failure but will in future WP releases. Flag to the plugin developer.

---

## Checkpoint 2: PHP Version Compatibility Check

**Why this matters:** PHP version mismatches are the single most common cause of fatal errors after a host upgrade or plugin update. PHP 8.0+ introduced breaking changes (named arguments, union types, `match` expressions, `nullsafe` operator, removed `each()`, removed deprecated features). Many older plugins were not updated for PHP 8.x.

**Applies to:** `[ALL]`

### How to Check

**In WP Admin:**
1. Go to **Tools > Site Health > Info > Server**.
2. Find `PHP Version`.

**Via WP-CLI:**
```bash
php -v
wp --info | grep "PHP binary"
```

**Via phpinfo() (temporary):**
Create a file `phpinfo.php` in the WP root containing `<?php phpinfo(); ?>`, load it in a browser, note the version, then delete the file immediately.

**In cPanel/Plesk:**
Look under PHP Version Manager or MultiPHP Manager.

**In debug.log:**
- Fatal errors with `PHP Fatal error: Uncaught TypeError`, `Cannot use 'match' as function name`, or `Declaration of X must be compatible` are PHP 8.x incompatibility signals.

### Pass Criteria
- PHP version meets or exceeds the plugin's `Requires PHP` header value.
- PHP version is in active support (currently: 8.1, 8.2, 8.3 as of 2025). PHP 7.4 is EOL.
- No PHP version-specific fatal errors in the debug log.

### Fail Criteria
- PHP is below the plugin's minimum requirement.
- PHP is EOL (7.4 or below) — security risk regardless of compatibility.
- Fatal errors in log reference PHP 8.x syntax or removed functions.

### If It Fails
1. **PHP too low:** Ask the user to upgrade PHP via their hosting control panel. Warn them to test on staging first — upgrading PHP can break other plugins.
2. **PHP too high / breaking changes:** Identify the specific function or syntax error from the debug log. Check if a newer plugin version resolves it. If not, the user must either downgrade PHP (temporary mitigation) or the plugin needs a patch.
3. **EOL PHP:** Flag as a critical security risk. Recommend upgrade to PHP 8.2 or 8.3 as the priority action regardless of the current issue.

---

## Checkpoint 3: Plugin Version vs. Requirements Check

**Why this matters:** Users often report issues on outdated plugin versions that were fixed in a subsequent release. Conversely, a very recent update may have introduced a regression. Always establish the exact version in use before any other troubleshooting.

**Applies to:** `[ALL]`

### How to Check

**In WP Admin:**
1. Go to **Plugins > Installed Plugins**. Find the plugin. Note the version number displayed.
2. Compare against the latest stable release on WordPress.org or the vendor's changelog.

**Via WP-CLI:**
```bash
wp plugin get <plugin-slug> --fields=name,version,status,update
wp plugin list --update=available
```

**In the plugin's file system:**
- Open the main plugin file (e.g., `wp-content/plugins/plugin-name/plugin-name.php`) and read the `Version:` header line.

**Check dependencies:**
- Some plugins declare dependencies on other plugins (e.g., WooCommerce). Verify all declared dependencies are present and meet the minimum version.

### Pass Criteria
- Plugin is running the latest stable version OR is within one minor version of latest.
- All required dependencies are active and meet minimum versions.
- No pending updates flagged in WP Admin.

### Fail Criteria
- Plugin is 2+ major versions behind latest.
- A required dependency is missing, deactivated, or outdated.
- The version in use is a known-broken release (check changelog for "Fixed" entries covering the symptom).

### If It Fails
1. **Outdated plugin:** Ask the user to update to the latest version (on staging first if possible). Re-test after update.
2. **Missing dependency:** Activate the dependency. If the dependency itself causes conflicts, treat that as a separate Checkpoint 5 investigation.
3. **Known bad release:** Identify the release that fixed the issue from the changelog. Help the user either update or roll back to the last stable version.
4. **Recent update caused regression:** Roll back to the previous version using a backup or a version rollback plugin. Report the regression to the plugin developer.

---

## Checkpoint 4: Debug Log Analysis

**Why this matters:** WordPress's debug log (`wp-content/debug.log`) is the ground truth of what PHP is executing. Fatal errors, warnings, notices, and deprecated calls all appear here. Most issues leave a trace. This checkpoint is mandatory — never troubleshoot blindly without enabling and reading the log.

**Applies to:** `[ALL]`

### How to Enable Debug Logging

Add to `wp-config.php` above the `/* That's all, stop editing! */` line:

```php
define( 'WP_DEBUG', true );
define( 'WP_DEBUG_LOG', true );
define( 'WP_DEBUG_DISPLAY', false );  // Do not display errors on screen (security)
define( 'WP_DEBUG_LOG', '/absolute/path/to/debug.log' ); // Optional: custom path
```

**Note for managed hosts (WP Engine, Kinsta):** Debug logging is enabled via the host's dashboard, not wp-config.php directly. Some managed hosts redirect logs to their own log viewer.

**Note for [LOCAL]:** LocalWP exposes logs in the site's "Logs" tab. DevKinsta provides a log viewer in the app.

### How to Read the Log

**Via WP-CLI:**
```bash
wp --debug 2>&1 | head -50          # Real-time WP-CLI debug output
tail -100 wp-content/debug.log      # Last 100 lines
grep "Fatal" wp-content/debug.log   # Filter fatals only
grep "PHP Fatal\|PHP Warning\|PHP Notice\|PHP Deprecated" wp-content/debug.log | sort | uniq -c | sort -rn
```

**Key patterns to identify:**
- `PHP Fatal error` — execution-stopping errors. Must be fixed.
- `PHP Warning` — non-fatal but indicates a problem. Investigate.
- `PHP Notice` — informational; may indicate code quality issues.
- `PHP Deprecated` — function/feature will be removed. Flag for future.
- `WordPress database error` — DB query failures.

**Timestamp analysis:** Note whether errors occur continuously or only at specific times (e.g., during cron, during backup jobs, under specific user actions).

### Pass Criteria
- Debug log is empty or contains only low-severity notices unrelated to the reported issue.
- No fatal errors in the timeframe of the reported problem.

### Fail Criteria
- Fatal errors present in the log.
- Warnings or notices that directly name files/functions related to the reported plugin or feature.
- Database errors in the log.
- Log file is very large (>10MB) — indicates chronic errors.

### If It Fails
1. Read the **first** fatal error at the timestamp of the reported issue — this is the root cause. Subsequent errors are often cascading effects.
2. Note the **file path and line number** in the error. If it points to a third-party plugin, that plugin is the likely cause.
3. Cross-reference the error signature against the Error Pattern Library (`wp-error-patterns.md`).
4. If the log is enormous, clear it (rename or delete it), reproduce the issue, then read the fresh log.

---

## Checkpoint 5: Plugin Conflict Check

**Why this matters:** WordPress's open plugin ecosystem means any two plugins can register conflicting hooks, load conflicting JavaScript libraries, or clobber each other's database options. Plugin conflicts are responsible for an estimated 30-40% of "the plugin stopped working" reports.

**Applies to:** `[ALL]`

### How to Check

**Standard conflict test (always start here):**
1. Deactivate all plugins **except** the plugin being troubleshot.
2. Test whether the issue persists.
3. If issue is gone → a deactivated plugin was the cause.
4. Reactivate plugins one at a time, testing after each, until the issue returns. The last-activated plugin is the conflict.

**If you cannot deactivate all plugins (production site):**
1. Use a staging environment (clone the site first).
2. Or use the **Health Check & Troubleshooting** plugin (WordPress.org) which allows per-user plugin deactivation without affecting live visitors.

**Via WP-CLI (faster for large plugin sets):**
```bash
wp plugin deactivate --all
wp plugin activate <target-plugin-slug>
# Test, then reactivate in batches
```

**Binary search method (for large numbers of plugins):**
1. Deactivate half the plugins.
2. Test. If issue persists, the conflict is in the active half. If gone, it's in the deactivated half.
3. Repeat until the conflicting plugin is isolated.

**Signals in the debug log:**
- Multiple plugins registering the same hook with conflicting logic.
- `Cannot redeclare function` errors (two plugins defining the same function name).
- `Headers already sent` from a plugin that outputs before WP does.

### Pass Criteria
- Issue persists with only the target plugin active — not a conflict.
- Issue disappears with all other plugins deactivated — conflict confirmed, proceed to identify.

### Fail Criteria (conflict confirmed)
- Issue disappears when other plugins are deactivated.
- A specific plugin, when reactivated alongside the target, reproduces the issue.

### If It Fails
1. Identify the conflicting plugin by name and version.
2. Check if either plugin has a known compatibility note in their changelogs or support forums.
3. Determine if both plugins are serving the same purpose (e.g., two caching plugins, two SEO plugins) — if so, one should be removed.
4. If both plugins are necessary, report the conflict to both plugin developers with the exact reproduction steps.
5. As a temporary workaround, check if load order can be adjusted or if one plugin has a setting to disable the conflicting feature.

---

## Checkpoint 6: Theme Conflict Assessment

**Why this matters:** Themes are plugins with styling — they can enqueue conflicting scripts, override template functions, or add hooks that interfere with plugin output. A common mistake is assuming a plugin is broken when the active theme is the cause.

**Applies to:** `[ALL]`

### How to Check

**Standard theme conflict test:**
1. Switch the active theme to **Twenty Twenty-Four** (or any default WordPress theme).
2. Reproduce the issue.
3. If issue disappears → the active theme (or its child theme) is the conflict.

**If switching themes is not possible (production):**
1. Use a staging site clone.
2. Or use the **Health Check & Troubleshooting** plugin to switch theme per-user.

**Check functions.php:**
- Open `wp-content/themes/<active-theme>/functions.php`.
- Look for hook manipulations: `remove_action`, `remove_filter`, `add_filter` on WordPress core hooks.
- Look for script/style dequeues: `wp_dequeue_script`, `wp_dequeue_style` — these can strip plugin assets.

**Check child theme:**
- If a child theme is active, also check the parent theme's `functions.php`.

**Page builder considerations:**
- If the theme uses Elementor, Divi, Beaver Builder, or WPBakery, the page builder itself may be the conflict source (treat like a plugin in Checkpoint 5).

### Pass Criteria
- Issue persists with a default WordPress theme — not a theme conflict.
- Theme's `functions.php` contains no hooks that interfere with the plugin.

### Fail Criteria
- Issue disappears with the default theme active.
- `functions.php` contains dequeued scripts or overridden hooks that affect the plugin.

### If It Fails
1. Identify whether the conflict is in the parent theme or child theme.
2. Check the theme's support forum for known plugin incompatibilities.
3. If the conflict is in the child theme's `functions.php`, identify and remove the conflicting hook.
4. If the conflict is in the parent theme, check for a theme update that addresses compatibility.
5. Recommend the user contact the theme developer with the specific conflict details.

---

## Checkpoint 7: Database Error Detection

**Why this matters:** WordPress is entirely database-driven. Corrupted tables, failed queries, connection limits, and missing tables all manifest as cryptic errors. Database errors often appear as "Error establishing a database connection," white screens, or broken admin features.

**Applies to:** `[ALL]`

### How to Check

**In WP Admin:**
1. Go to **Tools > Site Health**. Look for database-related warnings.
2. Go to **Tools > Database** (if WP-CLI Table Prefix tool or similar is present).

**Via WP-CLI:**
```bash
wp db check                          # Check all tables for corruption
wp db query "SHOW TABLE STATUS;"     # Show table status (look for 'in use' or 'crashed')
wp db query "SELECT VERSION();"      # MySQL/MariaDB version
wp option get siteurl                # Quick connectivity test
```

**Via phpMyAdmin / HeidiSQL / TablePlus:**
1. Open the database.
2. Select all tables.
3. Run **Repair Table** and **Optimize Table**.
4. Look for tables with `Status: crashed` in the table list.

**In debug.log:**
- `WordPress database error [Table '...wp_options' doesn't exist]` — missing table.
- `WordPress database error [Lost connection to MySQL server]` — DB server instability.
- `WordPress database error [Deadlock found]` — concurrent write conflicts.
- `WordPress database error [Table ... is marked as crashed]` — corruption.

**Check wp-config.php credentials:**
```
DB_NAME, DB_USER, DB_PASSWORD, DB_HOST
```
Verify these match the actual database credentials (especially after migration or host change).

### Pass Criteria
- `wp db check` reports no errors.
- All tables present and none marked as crashed.
- `wp-config.php` credentials match the database.
- No database errors in debug.log.

### Fail Criteria
- `wp db check` reports errors.
- Tables are crashed or missing.
- "Error establishing a database connection" on the site.
- Database errors appear in the debug log.

### If It Fails
1. **Crashed tables:** Run `REPAIR TABLE wp_tablename;` in phpMyAdmin or via WP-CLI: `wp db query "REPAIR TABLE wp_options;"`. For all tables: `wp db repair`.
2. **Missing tables:** A plugin may have failed to create its tables on activation. Deactivate and reactivate the plugin. If tables still missing, check the plugin's activation hook for DB creation logic.
3. **Connection error:** Verify credentials in `wp-config.php`. Check if the DB host is accessible (some hosts use `localhost`, others use a socket path or remote IP).
4. **Lost connection / too many connections:** This is a server-level issue. Escalate to hosting support. As a workaround, check if any plugin is holding open DB connections.
5. **Deadlocks:** Usually transient. If recurring, it indicates a plugin with poorly written DB transactions. Check debug.log for the query causing the deadlock and identify the plugin.

---

## Checkpoint 8: Memory Limit Analysis

**Why this matters:** WordPress and PHP both enforce memory limits. When a process exceeds the limit, PHP kills it with a `Fatal error: Allowed memory size of X bytes exhausted` error. Backup plugins, image processors, importers, and complex queries are frequent offenders.

**Applies to:** `[ALL]` (limits vary by environment)

### How to Check

**In WP Admin:**
1. Go to **Tools > Site Health > Info > Server**.
2. Note `PHP Memory Limit` and `WordPress Memory Limit`.

**Via WP-CLI:**
```bash
php -i | grep memory_limit          # PHP.ini memory limit
wp --info | grep "PHP Memory Limit" # WordPress's view of PHP memory
wp eval 'echo WP_MEMORY_LIMIT;'     # WP_MEMORY_LIMIT constant
wp eval 'echo WP_MAX_MEMORY_LIMIT;' # Admin memory limit
```

**Via phpinfo():** `memory_limit` in the Core section.

**In debug.log:**
- `PHP Fatal error: Allowed memory size of 134217728 bytes exhausted (tried to allocate X bytes) in /path/to/file.php`
- Note: 134217728 bytes = 128MB. Common limits: 64M, 128M, 256M, 512M.

**Typical memory requirements:**
- WordPress core: ~40MB minimum
- WordPress recommended: 64MB
- WooCommerce stores: 128-256MB
- Backup plugins: 256-512MB
- Image processing (heavy): 512MB+

### Pass Criteria
- `memory_limit` in PHP is at least 256MB for a standard WordPress install.
- No memory exhaustion errors in the debug log.
- WordPress `WP_MEMORY_LIMIT` is at least 128M; `WP_MAX_MEMORY_LIMIT` is at least 256M.

### Fail Criteria
- `memory_limit` is 64M or below.
- Memory exhaustion fatal errors in the debug log.
- Process silently dies (WSOD) during known memory-intensive operations.

### If It Fails

**Increase memory limit (in order of preference):**

1. **In `wp-config.php`:**
```php
define( 'WP_MEMORY_LIMIT', '256M' );
define( 'WP_MAX_MEMORY_LIMIT', '512M' );
```

2. **In `.htaccess`** (Apache, `[SHARED]`):**
```
php_value memory_limit 256M
```

3. **In `php.ini`** (`[VPS/DEDI]`, or `[LOCAL]`):**
```ini
memory_limit = 256M
```

4. **Via WP-CLI** (temporary test):
```bash
php -d memory_limit=512M wp <command>
```

5. **Via hosting control panel** (`[SHARED]`): Many cPanel hosts allow per-account PHP memory limit configuration.

**Note for `[MANAGED]`:** Memory limits on managed hosts (WP Engine: 256MB, Kinsta: varies by plan) are set by the host. Contact the host to increase.

---

## Checkpoint 9: File Permission Issues

**Why this matters:** WordPress must be able to read plugin files, write to `wp-content/uploads`, and sometimes write to the root directory (for plugin/theme updates). Incorrect permissions cause "failed to open stream: Permission denied" errors, failed uploads, failed auto-updates, and failed backup creation.

**Applies to:** `[ALL]` (most common on `[SHARED]` and `[VPS/DEDI]`)

### Recommended Permission Structure

| Path | Recommended | Maximum |
|---|---|---|
| Directories | 755 | 755 |
| Files | 644 | 644 |
| `wp-config.php` | 600 | 644 |
| `wp-content/uploads/` | 755 | 777 (never in production) |

**Owner:** Files should be owned by the web server user (commonly `www-data`, `apache`, `nginx`, or the cPanel account user).

### How to Check

**Via SSH:**
```bash
ls -la /path/to/wp-content/uploads/    # Check uploads permissions
stat /path/to/wp-content/               # Detailed permissions
find /path/to/wordpress -type d -not -perm 755   # Find directories with wrong perms
find /path/to/wordpress -type f -not -perm 644   # Find files with wrong perms
```

**Via WP-CLI:**
```bash
wp eval 'var_dump(is_writable(WP_CONTENT_DIR . "/uploads/"));'
wp eval 'var_dump(is_readable(ABSPATH . "wp-config.php"));'
```

**Via WP Admin:**
- Go to **Tools > Site Health**. Look for filesystem permission warnings.
- Attempt to upload a media file. If it fails with a permission error, `wp-content/uploads` is not writable.

**In debug.log:**
- `PHP Warning: file_put_contents(/path/to/file): failed to open stream: Permission denied`
- `PHP Warning: mkdir(): Permission denied in /path/to/plugin`
- `PHP Warning: copy(/path): failed to open stream: Permission denied`

### Pass Criteria
- Directories are 755, files are 644.
- `wp-content/uploads` is writable by the web server process.
- Media uploads succeed.
- Plugin updates complete without errors.

### Fail Criteria
- Permission denied errors in debug.log.
- Media upload failures citing permission errors.
- Plugin update failures citing inability to write files.

### If It Fails

**Via SSH (fix permissions):**
```bash
find /path/to/wordpress -type d -exec chmod 755 {} \;
find /path/to/wordpress -type f -exec chmod 644 {} \;
chown -R www-data:www-data /path/to/wordpress   # Adjust user as needed
```

**Via cPanel File Manager:** Select files/folders, use the "Change Permissions" option.

**For backup plugins specifically:** Ensure the backup destination directory (custom path) is writable by the web server.

**Note for `[MANAGED]`:** File permissions are managed by the host. Contact support if permission errors occur — direct SSH chmod may not be possible or may be reset.

---

## Checkpoint 10: Cache-Related Issues

**Why this matters:** Caching plugins, server-level caching (Nginx FastCGI cache, Varnish, LiteSpeed), CDN caches, and browser caches can all serve stale content that makes a fixed issue appear broken, or a broken state appear fixed. Cache issues mask the true state of the site.

**Applies to:** `[ALL]` (especially `[MANAGED]` and sites with caching plugins)

### How to Check

**Identify caching layers:**
1. **Plugin-level:** Look for WP Super Cache, W3 Total Cache, WP Rocket, LiteSpeed Cache, Autoptimize, Hummingbird, Breeze, SG Optimizer.
2. **Server-level:** Check with the host. WP Engine, Kinsta, and most managed hosts have built-in page caching. LiteSpeed servers have LSCache.
3. **CDN-level:** Check if Cloudflare, Sucuri, or another CDN is active.
4. **Object cache:** Check `wp-content/object-cache.php` exists (Redis or Memcached in use).

**Quick cache test:**
- Add `?nocache=1` or `?cache_buster=<random>` to the URL (may bypass some caches).
- Open the page in a private/incognito browser window.
- Check the response headers: `X-Cache: HIT` means cached; `X-Cache: MISS` means not cached.
- Use `curl -I https://example.com` to inspect headers without browser cache.

**In WP Admin:**
- Go to the caching plugin's settings and use the "Clear All Cache" button.
- For WP Engine: Use the "Flush All Caches" button in the WP Engine plugin.
- For Kinsta: Use the "Clear Cache" option in the MyKinsta dashboard.

**Via WP-CLI:**
```bash
wp cache flush             # Flush object cache
wp super-cache flush       # WP Super Cache
wp w3-total-cache flush    # W3 Total Cache
wp rocket clean --confirm  # WP Rocket
```

### Pass Criteria
- After clearing all cache layers, the issue either persists (cache was not the cause) or resolves (cache was serving stale/broken content).
- No stale content is being served after a cache purge.

### Fail Criteria (cache was the issue)
- Issue resolves after clearing cache.
- After the fix was applied, cache was still serving the old broken page.

### If It Fails
1. Clear cache at all layers: plugin, server, CDN.
2. Verify the cache expiry/TTL settings are reasonable.
3. If a plugin update or settings change was made, always follow with a full cache purge.
4. If using Cloudflare, purge via the Cloudflare dashboard or API.
5. For object cache (Redis/Memcached) issues: `wp cache flush` or restart the cache service.
6. If cache is causing persistent issues (e.g., admin screens being cached), check whether the caching plugin is configured to exclude admin (`/wp-admin/`) and logged-in users.

---

## Checkpoint 11: Server Configuration (mod_rewrite / .htaccess)

**Why this matters:** WordPress relies heavily on Apache's `mod_rewrite` (or Nginx's equivalent `try_files` directive) for pretty permalinks, REST API routing, and plugin URL structures. A corrupt or missing `.htaccess`, disabled `mod_rewrite`, or incorrect Nginx config causes 404 errors, broken API calls, and failed redirects.

**Applies to:** `[SHARED]`, `[VPS/DEDI]` (Apache/Nginx). Less applicable to `[MANAGED]` (host manages server config) and `[LOCAL]`.

### How to Check

**Re-save permalinks (most common fix, always try first):**
1. Go to **Settings > Permalinks**.
2. Click **Save Changes** without changing anything.
3. This regenerates `.htaccess` with the correct WordPress rewrite rules.

**Check `.htaccess` integrity:**
Open the `.htaccess` file in the WordPress root. It must contain:

```apache
# BEGIN WordPress
<IfModule mod_rewrite.c>
RewriteEngine On
RewriteBase /
RewriteRule ^index\.php$ - [L]
RewriteCond %{REQUEST_FILENAME} !-f
RewriteCond %{REQUEST_FILENAME} !-d
RewriteRule . /index.php [L]
</IfModule>
# END WordPress
```

**Check mod_rewrite is enabled (Apache, `[VPS/DEDI]`):**
```bash
apache2ctl -M | grep rewrite         # Should show 'rewrite_module'
sudo a2enmod rewrite                 # Enable if missing
sudo service apache2 restart
```

**Check AllowOverride (Apache `[VPS/DEDI]`):**
In the Apache virtual host config or `httpd.conf`, the WordPress directory must have:
```apache
<Directory /path/to/wordpress>
    AllowOverride All
</Directory>
```

**For Nginx:**
WordPress rewrite rules are in the server block. Look for:
```nginx
location / {
    try_files $uri $uri/ /index.php?$args;
}
```

**Via WP-CLI:**
```bash
wp rewrite flush             # Flush rewrite rules
wp rewrite list              # Show all registered rewrite rules
```

### Pass Criteria
- `.htaccess` contains the correct WordPress rewrite block.
- `mod_rewrite` is loaded (Apache).
- `AllowOverride All` is set (Apache VPS).
- Permalinks load correctly.
- REST API base (`/wp-json/`) resolves.

### Fail Criteria
- 404 on posts that should exist.
- REST API returns 404 (not a JSON error, literally a 404 page).
- `.htaccess` is missing or corrupted.
- `mod_rewrite` is not loaded.

### If It Fails
1. **Regenerate `.htaccess`:** Go to Settings > Permalinks > Save Changes. If WP Admin is inaccessible, manually recreate the file with the standard WordPress rewrite block (shown above).
2. **Enable mod_rewrite** (`[VPS/DEDI]`): `sudo a2enmod rewrite && sudo service apache2 restart`.
3. **Set AllowOverride All** (`[VPS/DEDI]`): Edit the virtual host config file in `/etc/apache2/sites-available/`.
4. **For Nginx:** Ensure `try_files` is correctly configured. Contact the host if Nginx config is managed by them.
5. **Subdirectory installs:** Verify `RewriteBase` matches the subdirectory path.

---

## Checkpoint 12: REST API / AJAX Errors

**Why this matters:** Modern WordPress plugins — especially those with admin interfaces, settings panels, block editor integrations, and async operations — rely on the WordPress REST API (`/wp-json/`) and `admin-ajax.php`. Broken REST API or AJAX causes admin panels to appear blank, settings not to save, blocks to fail, and background tasks to silently die.

**Applies to:** `[ALL]`

### How to Check

**Test the REST API directly:**
```
https://example.com/wp-json/wp/v2/posts
```
- Expected: JSON response with post data.
- Bad outcomes: 404 (permalink/server config issue), 401/403 (authentication/permission issue), 500 (PHP error), empty response (plugin suppressing output).

**Via WP-CLI:**
```bash
wp --user=admin eval 'echo rest_url();'   # Confirm REST URL
wp eval 'var_dump(rest_get_url_prefix());'
```

**In WP Admin:**
- Go to **Tools > Site Health**. Look for "The REST API encountered an error" warning.
- The Site Health page tests the REST API automatically.

**Check admin-ajax.php:**
```
https://example.com/wp-admin/admin-ajax.php
```
- Expected response: `0` (correct — no action specified, but it loaded).
- 404: Server config blocking `wp-admin/`.
- 403: Security plugin blocking the request.
- 500: PHP fatal error.

**In browser Developer Tools > Network tab:**
1. Open the admin panel or the affected page.
2. Look for red (failed) XHR/Fetch requests.
3. Note the URL, status code, and response body.

**In debug.log:**
- REST API errors often produce `PHP Fatal error` or `PHP Warning` entries visible in the log.
- Look for errors timestamped at the same time as the failed request.

**Common REST API blockers:**
- Security plugins (Wordfence, iThemes Security, All In One WP Security) blocking REST API.
- Basic auth on staging environments blocking REST calls.
- A plugin using `add_filter('rest_authentication_errors', ...)` incorrectly.
- Permalink structure not set (REST URL won't resolve).

### Pass Criteria
- `/wp-json/` returns valid JSON.
- `admin-ajax.php` returns `0`.
- No failed XHR requests in browser console during admin use.
- Site Health shows no REST API errors.

### Fail Criteria
- REST API returns non-JSON response or HTTP error (401, 403, 404, 500).
- `admin-ajax.php` returns anything other than `0` or a valid action response.
- Admin panels show spinners that never resolve.
- Browser network tab shows failed API calls.

### If It Fails
1. **404 on REST API:** Go to Settings > Permalinks > Save Changes. If still 404, check Checkpoint 11 (server config).
2. **401/403 on REST API:** Check if a security plugin is blocking it. Check Settings > Permalinks > Save Changes first. Check `functions.php` for REST API disable hooks (`add_filter('rest_enabled', ...)`).
3. **500 on REST API:** Check debug.log for the fatal error. Fix the PHP error identified there.
4. **Security plugin blocking:** Temporarily deactivate security plugins (test environment) to confirm. Then whitelist the REST API endpoint in the security plugin's settings.
5. **Basic auth on staging:** Configure the plugin to send authentication headers, or whitelist the staging IP.

---

## Checkpoint 13: JavaScript Console Errors

**Why this matters:** PHP errors stop server-side execution, but JavaScript errors stop client-side execution silently (from the user's perspective). A broken admin panel, a non-working button, a failed upload UI, or a missing feature often points to a JavaScript error that PHP debug logging will never capture.

**Applies to:** `[ALL]`

### How to Check

**Open browser Developer Tools:**
1. Press `F12` (Windows/Linux) or `Cmd+Option+I` (Mac).
2. Click the **Console** tab.
3. Reload the page.
4. Look for red error messages.

**Common JS error patterns:**
- `Uncaught TypeError: X is not a function` — a function was called that doesn't exist (script load order issue, or a dependency missing).
- `Uncaught ReferenceError: X is not defined` — a variable or object is undefined (script not loaded, or loaded in wrong scope).
- `Failed to load resource: the server responded with a status of 404` — a script or style file is missing.
- `Uncaught SyntaxError` — malformed JavaScript (usually in a theme's custom JS or an inline script).
- `jQuery is not defined` — jQuery was dequeued by a plugin or theme, or loaded incorrectly.
- CORS errors — a script is being blocked by cross-origin policy.

**Check the Network tab:**
1. Click the **Network** tab.
2. Filter by **JS**.
3. Look for red entries (404 or 500 on script files).

**Via WP-CLI (check enqueued scripts):**
```bash
wp eval 'global $wp_scripts; print_r(array_keys($wp_scripts->registered));'
```

**Common causes of JS errors in WordPress:**
- Plugin A dequeues jQuery or a shared library.
- Two plugins loading different versions of the same library (e.g., two versions of Select2 or Moment.js).
- A plugin's script is not wrapped in a DOM-ready handler.
- Script depends on a localized variable (`wp_localize_script`) that wasn't output.
- `defer` or `async` attribute added to a script that has inline dependents.

### Pass Criteria
- No red errors in the browser console.
- All script files load with 200 status.
- All expected UI interactions function correctly.

### Fail Criteria
- Console shows JavaScript errors correlated with the broken feature.
- Script files return 404 (missing files).
- jQuery or other dependencies return "not defined" errors.

### If It Fails
1. **jQuery not defined:** Check if a plugin or theme is moving jQuery to the footer or replacing it with a CDN version. In `wp-config.php`, check for `SCRIPT_DEBUG`. Ensure no plugin is calling `wp_deregister_script('jquery')`.
2. **Script 404:** The plugin's assets may not have been correctly installed. Deactivate and reactivate the plugin. Check the file exists on disk.
3. **Conflict between JS libraries:** Use the Network tab to identify which plugin enqueues which version. See if either plugin has a setting to disable its bundled version of the shared library.
4. **CORS errors:** Check if the REST API or CDN is configured with correct Access-Control-Allow-Origin headers.
5. If the error names a specific file, identify which plugin owns that file by its path (`wp-content/plugins/<plugin-name>/`).

---

## Checkpoint 14: Database Query Analysis (Slow Queries / Missing Tables)

**Why this matters:** Slow or failed database queries cause timeouts, blank pages, and sluggish admin performance. Plugin updates sometimes fail to create their tables (if the activation hook doesn't fire). Heavy sites without indexes run queries that time out on shared hosting. Missing tables cause fatal plugin failures.

**Applies to:** `[ALL]` (slow query analysis more relevant to `[VPS/DEDI]` and `[MANAGED]`; missing tables `[ALL]`)

### How to Check

**Check for missing tables:**
```bash
wp db query "SHOW TABLES;"
wp db query "SHOW TABLES LIKE '%plugin_prefix%';"  # Replace with plugin's table prefix
```

Compare the table list to the plugin's documentation or database schema.

**Enable slow query log (`[VPS/DEDI]`):**
In MySQL/MariaDB config (`/etc/mysql/my.cnf` or `/etc/mysql/mysql.conf.d/mysqld.cnf`):
```ini
slow_query_log = 1
slow_query_log_file = /var/log/mysql/slow-query.log
long_query_time = 2
log_queries_not_using_indexes = 1
```
Restart MySQL: `sudo service mysql restart`

**Use Query Monitor plugin (recommended for admin analysis):**
1. Install and activate **Query Monitor** (WordPress.org, free).
2. Navigate to the affected admin page.
3. Click the **Query Monitor** toolbar item.
4. Review the Queries tab — look for queries >100ms, duplicate queries (N+1 problem), or queries on missing tables.

**Via WP-CLI:**
```bash
wp db query "SELECT TABLE_NAME, TABLE_ROWS, DATA_LENGTH FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() ORDER BY DATA_LENGTH DESC;"
wp db query "EXPLAIN SELECT * FROM wp_options WHERE autoload='yes';"
```

**Check autoloaded options (common performance killer):**
```bash
wp db query "SELECT SUM(LENGTH(option_value)) as autoload_size FROM wp_options WHERE autoload='yes';"
```
If `autoload_size` exceeds 1MB (1,000,000 bytes), there is an autoload bloat problem.

**In debug.log:**
- `WordPress database error [Table 'dbname.wp_custom_table' doesn't exist]` — missing table.
- Slow page loads during specific operations.
- Timeout errors during cron jobs.

### Pass Criteria
- All tables expected by active plugins are present.
- No queries exceed 500ms in Query Monitor.
- Autoloaded options total under 1MB.
- No `Table doesn't exist` errors in debug.log.

### Fail Criteria
- Plugin-specific tables are missing.
- Queries exceed 1-2 seconds.
- Autoloaded options exceed 1MB.
- `Table doesn't exist` or `Unknown column` errors in debug.log.

### If It Fails
1. **Missing tables:** Deactivate and reactivate the plugin (this re-fires the activation hook which creates tables). If still missing, check the plugin's activation hook code or run the plugin's manual database repair function (if available).
2. **Slow queries:** Install Query Monitor to identify the culprit plugin. Check if the slow query's table has an index on the WHERE column. For `wp_options` autoload: use `wp_autoload_settings` tool or SQL to set `autoload='no'` on non-critical options.
3. **Autoload bloat:** Identify the plugin adding large autoloaded data. Check the plugin's settings for a "cleanup" or "optimize" option. Use: `UPDATE wp_options SET autoload='no' WHERE option_name='<option_name>';` for specific options (test on staging first).
4. **Timeout during backup/import:** Increase `max_execution_time` and `wait_timeout` in PHP.ini/MySQL config (`[VPS/DEDI]`). For `[SHARED]`, contact hosting support.

---

*End of WordPress Troubleshooting Master Checklist*
*Cross-reference: wp-error-patterns.md for specific error signature matching*
