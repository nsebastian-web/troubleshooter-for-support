# WordPress Common Fixes Reference

This document is a fix pattern library for the `ts-fix-suggester` sub-agent. Each fix is mapped to specific error types, symptoms, and scenarios. Fixes are organized from least invasive (no developer) to most invasive (code-level).

---

## 1. Quick Fixes (No Developer Needed)

These fixes can be safely performed by a support member or a non-technical site owner with basic file access (FTP/SFTP/cPanel File Manager or SSH).

---

### 1.1 Clear All Caches

Caching is the first thing to rule out for any display issue, post-update problem, or stale content. Always clear all cache layers in this order: plugin cache, server cache, CDN cache, browser cache.

**W3 Total Cache**
1. WP Admin > Performance > Dashboard > click "Empty All Caches"
2. Or via WP-CLI: `wp w3-total-cache flush all`
3. To purge from terminal: delete contents of `wp-content/cache/` subdirectories

**WP Super Cache**
1. WP Admin > Settings > WP Super Cache > Contents tab > click "Delete Cache"
2. Or via WP-CLI: `wp super-cache flush`
3. Manual: delete all files inside `wp-content/cache/supercache/`

**LiteSpeed Cache**
1. WP Admin > LiteSpeed Cache > Toolbox > Purge All
2. Or via WP-CLI: `wp litespeed-purge all`
3. If plugin inaccessible: connect via SSH and run `wp litespeed-purge all --path=/var/www/html`

**Cloudflare Cache**
1. Cloudflare Dashboard > your domain > Caching > Configuration > Purge Everything
2. Or via API:
   ```bash
   curl -X POST "https://api.cloudflare.com/client/v4/zones/{ZONE_ID}/purge_cache" \
     -H "X-Auth-Email: user@example.com" \
     -H "X-Auth-Key: {API_KEY}" \
     -H "Content-Type: application/json" \
     --data '{"purge_everything":true}'
   ```
3. For single URL: use "Custom Purge" > enter the specific URL

**WP Rocket**
1. WP Admin > WP Rocket > Dashboard > Clear Cache
2. Or via WP-CLI: `wp rocket clean --confirm`
3. Manual: delete `wp-content/cache/wp-rocket/{domain}/` contents

**Autoptimize**
1. WP Admin > Settings > Autoptimize > Cache Info > Delete Cache
2. Manual: delete `wp-content/cache/autoptimize/` contents

**Object Cache (Redis/Memcached)**
1. WP Admin > Tools > Object Cache Pro or Redis Object Cache > Flush Cache
2. Or via WP-CLI: `wp cache flush`
3. Via Redis CLI: `redis-cli FLUSHDB`
4. Manual: delete `wp-content/object-cache.php` to disable object caching entirely (safe)

---

### 1.2 Deactivate All Plugins via FTP/SFTP

Use when the WordPress admin is inaccessible (500 error, white screen, redirect loop) and the cause is suspected to be a plugin.

**Method 1: Rename plugins folder (deactivates all)**
1. Connect via FTP/SFTP or cPanel File Manager
2. Navigate to `wp-content/`
3. Rename `plugins` folder to `plugins_disabled`
4. Test the site — if it loads, a plugin was the cause
5. Rename back to `plugins`
6. Reactivate plugins one by one to find the culprit

**Method 2: Rename a single plugin folder (deactivates one)**
1. Navigate to `wp-content/plugins/`
2. Rename `{plugin-slug}` to `{plugin-slug}_disabled`
3. WordPress will deactivate it automatically on next load
4. Rename back to `{plugin-slug}` to reactivate (then go to WP Admin > Plugins to reactivate)

**Method 3: Via WP-CLI (fastest)**
```bash
# Deactivate all plugins
wp plugin deactivate --all

# Deactivate a single plugin
wp plugin deactivate woocommerce

# List active plugins
wp plugin list --status=active

# Reactivate all
wp plugin activate --all
```

**Method 4: Via database (when WP-CLI unavailable)**

In phpMyAdmin or MySQL:
```sql
-- Deactivate all plugins (back up this value first)
SELECT option_value FROM wp_options WHERE option_name = 'active_plugins';

-- Then set to empty
UPDATE wp_options SET option_value = 'a:0:{}' WHERE option_name = 'active_plugins';

-- To restore, set option_value back to the original serialized array
```

---

### 1.3 Switch Theme via Database (When Locked Out)

Use when the active theme is causing a fatal error and the admin is inaccessible.

**Via phpMyAdmin or MySQL:**
```sql
-- Check current theme
SELECT option_value FROM wp_options WHERE option_name = 'template';
SELECT option_value FROM wp_options WHERE option_name = 'stylesheet';

-- Switch to Twenty Twenty-Four (default theme — verify it exists in wp-content/themes/)
UPDATE wp_options SET option_value = 'twentytwentyfour' WHERE option_name = 'template';
UPDATE wp_options SET option_value = 'twentytwentyfour' WHERE option_name = 'stylesheet';
UPDATE wp_options SET option_value = 'Twenty Twenty-Four' WHERE option_name = 'current_theme';
```

**Via WP-CLI:**
```bash
# List available themes
wp theme list

# Activate a theme
wp theme activate twentytwentyfour
```

**Important:** After switching, the original theme's widget areas and customizer settings will not be lost — they are stored in the database under their own option names. Switching back will restore them.

---

### 1.4 Increase PHP Memory Limit

**Symptom:** `PHP Fatal error: Allowed memory size of X bytes exhausted`

Apply changes in this order (first one that works takes effect):

**Option A: wp-config.php** (preferred — WordPress-level)
```php
define( 'WP_MEMORY_LIMIT', '512M' );
define( 'WP_MAX_MEMORY_LIMIT', '512M' ); // for wp-admin
```
Place before the `/* That's all, stop editing! */` line.

**Option B: .htaccess** (Apache only)
```apache
php_value memory_limit 512M
```

**Option C: php.ini** (if writable — cPanel or root SSH)
```ini
memory_limit = 512M
```

Create or edit `php.ini` in the root of the WordPress installation. On cPanel, a `php.ini` in the document root is read automatically on some configurations. Check with `php -i | grep memory_limit` after saving.

**Option D: .user.ini** (PHP-FPM — common on Nginx hosts)
```ini
memory_limit = 512M
```
Place in the WordPress root. Takes effect after PHP-FPM cache expires (up to 5 minutes), or force with: `kill -USR2 $(cat /var/run/php/php8.2-fpm.pid)`

**Option E: WP-CLI override (temporary, for testing)**
```bash
WP_CLI_PHP_ARGS='-dmemory_limit=1G' wp --info
```

**Verification:**
```bash
wp eval 'echo WP_MEMORY_LIMIT;'
# or
php -r "echo ini_get('memory_limit');"
```

---

### 1.5 Fix File Permissions

**Correct permissions:**
- Directories: `755` (owner: read/write/execute, group: read/execute, world: read/execute)
- Files: `644` (owner: read/write, group: read, world: read)
- `wp-config.php`: `640` or `600` (no world read)
- Never set `777` on anything

**Fix all at once via SSH:**
```bash
# Replace /var/www/html with your WordPress root
WP_ROOT="/var/www/html"

find "$WP_ROOT" -type d -exec chmod 755 {} \;
find "$WP_ROOT" -type f -exec chmod 644 {} \;
chmod 640 "$WP_ROOT/wp-config.php"
```

**Fix ownership (run as root or sudo):**
```bash
# Replace www-data with the web server user (apache, nginx, nobody, etc.)
chown -R www-data:www-data /var/www/html/
```

**Check current ownership:**
```bash
ls -la /var/www/html/wp-content/
stat /var/www/html/wp-config.php
```

**Specific symptoms and causes:**
| Symptom | Likely Permission Issue |
|---------|------------------------|
| Cannot upload media | `wp-content/uploads/` not writable by web server |
| Plugin/theme install fails | `wp-content/plugins/` or `wp-content/themes/` not writable |
| Blank page on theme activation | Theme files not readable (444 or 400) |
| `.htaccess` won't save | WordPress root not writable by web server |
| Forbidden 403 on specific files | Files set to 600 or 000 |

---

### 1.6 Enable and Disable WP_DEBUG Safely

**Enable debugging (never do this on live production without `WP_DEBUG_DISPLAY false`):**
```php
// Add to wp-config.php BEFORE "That's all, stop editing!" line
define( 'WP_DEBUG', true );
define( 'WP_DEBUG_LOG', true );       // log to wp-content/debug.log
define( 'WP_DEBUG_DISPLAY', false );  // DO NOT show errors on screen in production
@ini_set( 'display_errors', 0 );      // belt and suspenders
```

**Disable debugging (production-safe defaults):**
```php
define( 'WP_DEBUG', false );
define( 'WP_DEBUG_LOG', false );
define( 'WP_DEBUG_DISPLAY', false );
```

**Enable Script Debugging (for JS/CSS issues):**
```php
define( 'SCRIPT_DEBUG', true );  // loads unminified JS/CSS
```

**Safely check if WP_DEBUG is already defined:**
```bash
grep -n "WP_DEBUG\|SCRIPT_DEBUG" /var/www/html/wp-config.php
```

**After enabling, watch the log in real time:**
```bash
tail -f /var/www/html/wp-content/debug.log
```

**Disable after diagnosis — do not leave `WP_DEBUG_DISPLAY true` on production. It exposes file paths and can reveal sensitive information.**

---

### 1.7 Repair WordPress Database

Use when getting database errors, corrupted table notices, or after a server crash.

**Method 1: WordPress built-in repair (no login required)**

Add to `wp-config.php`:
```php
define( 'WP_ALLOW_REPAIR', true );
```

Then visit: `https://yoursite.com/wp-admin/maint/repair.php`

This page is accessible without login when `WP_ALLOW_REPAIR` is true. After repair, **remove the constant immediately**.

**Method 2: WP-CLI**
```bash
wp db check
wp db repair
wp db optimize
```

**Method 3: phpMyAdmin**
1. Open phpMyAdmin > select the WordPress database
2. Check all tables (checkbox at bottom: "Check All")
3. From the "With selected" dropdown: choose "Repair table"
4. Then choose "Optimize table"

**Method 4: MySQL directly (via SSH)**
```bash
mysqlcheck -u {db_user} -p {db_name} --auto-repair --optimize
```

**After repair, also run:**
```bash
wp cache flush
wp rewrite flush
```

---

### 1.8 Reset WordPress User Password via Database

Use when locked out of admin account and email is not working (e.g., email delivery broken, no email access).

**Method 1: phpMyAdmin**
1. Open phpMyAdmin > WordPress database > `wp_users` table
2. Find the row for the admin user (check `user_login` column)
3. Click Edit
4. Set `user_pass` field function to `MD5` and enter the new password in the value field
5. Save — WordPress will recognize MD5 on next login and upgrade it to bcrypt automatically

**Method 2: MySQL via SSH**
```bash
mysql -u {db_user} -p -e "UPDATE wp_users SET user_pass = MD5('NewPassword123!') WHERE user_login = 'admin';" {db_name}
```

**Method 3: WP-CLI (best method)**
```bash
wp user update admin --user_pass='NewSecurePassword123!'
# or by user ID
wp user update 1 --user_pass='NewSecurePassword123!'
```

**Method 4: Create a new admin user via database (when existing admin is unknown)**
```sql
-- Insert new user
INSERT INTO wp_users (user_login, user_pass, user_nicename, user_email, user_registered, user_status, display_name)
VALUES ('tempadmin', MD5('TempPass456!'), 'tempadmin', 'temp@example.com', NOW(), 0, 'Temp Admin');

-- Get the new user ID
SELECT ID FROM wp_users WHERE user_login = 'tempadmin';

-- Add admin capabilities (replace 99 with the actual ID from above)
INSERT INTO wp_usermeta (user_id, meta_key, meta_value)
VALUES (99, 'wp_capabilities', 'a:1:{s:13:"administrator";b:1;}');

INSERT INTO wp_usermeta (user_id, meta_key, meta_value)
VALUES (99, 'wp_user_level', '10');
```

---

## 2. Configuration Fixes

### 2.1 wp-config.php Constants

**Database configuration:**
```php
define( 'DB_NAME', 'database_name' );
define( 'DB_USER', 'database_username' );
define( 'DB_PASSWORD', 'database_password' );
define( 'DB_HOST', 'localhost' );  // may be 'localhost:3306' or a socket path
define( 'DB_CHARSET', 'utf8mb4' );
define( 'DB_COLLATE', '' );
```

**Site URL overrides (use when site is inaccessible due to wrong URL):**
```php
define( 'WP_HOME', 'https://example.com' );
define( 'WP_SITEURL', 'https://example.com' );
```

**Disable file editing (security hardening):**
```php
define( 'DISALLOW_FILE_EDIT', true );
define( 'DISALLOW_FILE_MODS', true );  // also blocks plugin/theme installs
```

**Force SSL for admin:**
```php
define( 'FORCE_SSL_ADMIN', true );
```

**Disable WP Cron (use server cron instead):**
```php
define( 'DISABLE_WP_CRON', true );
```
Then add a real cron job:
```bash
*/5 * * * * php /var/www/html/wp-cron.php > /dev/null 2>&1
# or via wget/curl:
*/5 * * * * curl -s https://example.com/wp-cron.php?doing_wp_cron > /dev/null 2>&1
```

**Autosave and revisions:**
```php
define( 'AUTOSAVE_INTERVAL', 300 );    // seconds between autosaves
define( 'WP_POST_REVISIONS', 5 );      // max revisions per post, or false to disable
```

**Increase upload limit via wp-config.php (some hosts honor this):**
```php
@ini_set( 'upload_max_filesize', '128M' );
@ini_set( 'post_max_size', '128M' );
```

**Trash behavior:**
```php
define( 'EMPTY_TRASH_DAYS', 7 );   // 0 to disable trash
```

**Cookie domain (for subdomain multisite or cross-domain login issues):**
```php
define( 'COOKIE_DOMAIN', '.example.com' );  // note leading dot
```

---

### 2.2 .htaccess Fixes

**Regenerate .htaccess via WP Admin:**
WP Admin > Settings > Permalinks > click "Save Changes" (no changes needed, just save)

**Regenerate via WP-CLI:**
```bash
wp rewrite flush --hard
```

**Standard WordPress .htaccess (single site):**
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

**Standard WordPress .htaccess (in subdirectory, e.g., /wordpress/):**
```apache
# BEGIN WordPress
<IfModule mod_rewrite.c>
RewriteEngine On
RewriteBase /wordpress/
RewriteRule ^index\.php$ - [L]
RewriteCond %{REQUEST_FILENAME} !-f
RewriteCond %{REQUEST_FILENAME} !-d
RewriteRule . /wordpress/index.php [L]
</IfModule>
# END WordPress
```

**Increase upload size limits via .htaccess (Apache):**
```apache
php_value upload_max_filesize 128M
php_value post_max_size 128M
php_value max_execution_time 300
php_value max_input_time 300
```

**Force HTTPS redirect:**
```apache
<IfModule mod_rewrite.c>
RewriteEngine On
RewriteCond %{HTTPS} off
RewriteRule ^(.*)$ https://%{HTTP_HOST}%{REQUEST_URI} [L,R=301]
</IfModule>
```

**Block xmlrpc.php (if not needed):**
```apache
<Files xmlrpc.php>
Order Deny,Allow
Deny from all
</Files>
```

**Block direct access to wp-config.php:**
```apache
<Files wp-config.php>
Order Allow,Deny
Deny from all
</Files>
```

---

### 2.3 PHP Version Changes

**cPanel:**
1. cPanel > Software > MultiPHP Manager
2. Select the domain
3. Choose PHP version from dropdown
4. Click Apply
5. Then go to MultiPHP INI Editor to adjust `memory_limit`, `upload_max_filesize`, etc.

**WP Engine:**
1. WP Engine Dashboard > your environment > PHP version
2. Select version from dropdown — takes effect immediately
3. PHP ini settings: WP Engine Dashboard > environment > PHP settings (limited set)

**Kinsta:**
1. MyKinsta > Sites > your site > Tools
2. PHP engine section > click "Modify" > select version
3. Confirm — takes effect within seconds

**SiteGround:**
1. Site Tools > Devs > PHP Manager
2. Select PHP version per domain
3. Customize PHP settings in the PHP variables tab

**Cloudways:**
1. Cloudways Platform > Servers > your server > Settings & Packages
2. PHP tab > select version > Save
3. Takes effect after server restart (offered as an option)

**Checking current PHP version:**
```bash
php -v
wp --info | grep "PHP version"
```

---

### 2.4 Database Repair and Optimize

```bash
# Full check and repair via WP-CLI
wp db check
wp db repair
wp db optimize

# Specific table repair
wp db query "REPAIR TABLE wp_options;"
wp db query "OPTIMIZE TABLE wp_options, wp_posts, wp_postmeta, wp_usermeta;"

# Check database size
wp db size --tables

# Export database (before any repair attempt)
wp db export backup-$(date +%Y%m%d-%H%M%S).sql

# Import database
wp db import backup.sql
```

**Common database errors and queries:**

Check for autoloaded options bloat (a common performance issue):
```sql
SELECT COUNT(*) as count, SUM(LENGTH(option_value)) as size
FROM wp_options
WHERE autoload = 'yes';

-- Find largest autoloaded options
SELECT option_name, LENGTH(option_value) as size, autoload
FROM wp_options
WHERE autoload = 'yes'
ORDER BY size DESC
LIMIT 20;
```

Fix duplicate meta keys:
```sql
DELETE pm FROM wp_postmeta pm
LEFT JOIN (
  SELECT MIN(meta_id) AS meta_id, post_id, meta_key
  FROM wp_postmeta
  GROUP BY post_id, meta_key
) AS keep ON keep.meta_id = pm.meta_id
WHERE keep.meta_id IS NULL;
```

---

## 3. Plugin Conflict Resolution Process

### 3.1 Binary Deactivation Method

This is the systematic process to identify which plugin causes a conflict. Use it any time you have a symptom that disappears when all plugins are deactivated.

**Step 1: Confirm baseline**
- Deactivate all plugins
- Confirm the issue is resolved
- If the issue persists with all plugins off, it is a theme or core issue — go to theme switch procedure

**Step 2: Binary split — Round 1**
- Divide plugins into two equal groups (Group A and Group B)
- Activate only Group A
- Test for the issue
  - Issue appears: the culprit is in Group A
  - Issue does not appear: the culprit is in Group B
- Deactivate all, activate only the culprit group

**Step 3: Binary split — Round 2**
- Divide the culprit group in half
- Activate half, test
- Repeat until you have one plugin

**Step 4: Verify**
- With all other plugins off, activate only the suspect plugin
- Confirm the issue appears
- Deactivate the suspect plugin, reactivate all others
- Confirm the issue is gone — this proves the conflict

**Step 5: Identify conflict pair**
- Now activate the suspect plugin along with all others one by one
- When the issue reappears, the last plugin activated is the conflict partner

**Example documentation for a conflict:**

```
Conflict identified: WooCommerce Subscriptions 5.6.0 conflicts with YITH WooCommerce Wishlist 3.22.0
Symptom: Fatal error on cart page when a subscription product is in cart AND wishlist plugin is active
Trigger: YITH Wishlist hooks into `woocommerce_add_to_cart` and modifies cart object before Subscriptions reads it
Workaround: Deactivate YITH Wishlist until either vendor releases patch
Escalation needed: Yes — both vendors must be notified
```

---

### 3.2 Testing Without Deactivating in Production

Use the **Health Check & Troubleshooting** plugin (official WordPress plugin).

**Install:**
```bash
wp plugin install health-check --activate
```

**How it works:**
- Creates a "Troubleshooting Mode" cookie in your browser
- While in Troubleshooting Mode: all plugins appear deactivated to you, but normal users see the full site
- Can selectively enable individual plugins in Troubleshooting Mode

**Steps:**
1. Install and activate Health Check & Troubleshooting
2. WP Admin > Tools > Site Health
3. Click the "Troubleshooting" tab
4. Click "Enable Troubleshooting Mode"
5. The site reloads — you now see it with all plugins deactivated (other visitors are unaffected)
6. Use "Toggle plugin" buttons to test individual plugins
7. Click "Disable Troubleshooting Mode" when done

**Limitation:** Troubleshooting Mode only affects your browser session. It cannot test issues that only occur for logged-out users or specific user roles.

---

### 3.3 Conflict Documentation Template

```
PLUGIN CONFLICT REPORT
======================
Date identified: YYYY-MM-DD
Reported by: [Support member name]
Ticket/Issue ID: #XXXXX

SYMPTOM
-------
What the user sees: [exact description]
When it happens: [page, action, user role]
Error message: [paste exact error]

PLUGINS INVOLVED
----------------
Plugin A: [name] [version] [URL]
Plugin B: [name] [version] [URL]
(add more if needed)

REPRODUCTION STEPS
------------------
1.
2.
3.

ENVIRONMENT
-----------
WordPress version:
PHP version:
Active theme:
Hosting:

WORKAROUND
----------
[Exact steps user can take right now]

ROOT CAUSE (if known)
---------------------
[Hook/filter collision, function redeclaration, etc.]

ESCALATION NEEDED
-----------------
[ ] No - workaround resolves it
[ ] Yes - developer required
[ ] Yes - external vendor must be contacted
```

---

## 4. Developer-Required Fixes

These issues cannot be resolved through the admin or configuration files. They require code changes. Use this section to triage and write escalation notes.

### 4.1 Hook and Filter Conflicts

**Symptoms:**
- Unexpected output appears or disappears when a plugin is active
- Action performs twice or not at all
- Plugin B's feature stops working only when Plugin A is active

**Information to gather for escalation:**
```
- Which hooks are involved (check with Query Monitor plugin: WP Admin > any page > QM toolbar > Hooks)
- Priority numbers of the conflicting callbacks
- The function/method names from each plugin attached to the hook
- Exact symptom and steps to reproduce
```

**Query Monitor can be installed temporarily:**
```bash
wp plugin install query-monitor --activate
```

**Escalation note template:**
```
DEVELOPER ESCALATION: Hook Conflict

Hook: {hook_name}
Conflict: {Plugin A} attaches {function_name} at priority {N}; {Plugin B} attaches {function_name} at priority {N}
Effect: [describe the unintended outcome]
Quick fix attempted: [what was tried, e.g., changing hook priority — did it work?]
Files involved: [list the files if known]
```

---

### 4.2 Database Schema Issues

**Symptoms:**
- "Table doesn't exist" database errors
- Plugin feature that requires its own tables is not working
- Post-migration or post-restore errors about missing columns

**Triage steps:**
```bash
# Check if a specific table exists
wp db query "SHOW TABLES LIKE 'wp_woocommerce_orders';"

# Check table structure
wp db query "DESCRIBE wp_woocommerce_orders;"

# Check for missing columns
wp db query "SHOW COLUMNS FROM wp_postmeta;"
```

**Escalation note:**
```
DEVELOPER ESCALATION: Database Schema Issue

Error: [exact SQL error]
Table: [table name]
Plugin that owns the table: [plugin name/version]
Trigger: [what action causes the error]
Current state: [does the table exist? is it missing a column?]
Environment: [was this a migration, restore, or fresh install?]
```

---

### 4.3 Code-Level PHP Errors

**Symptoms:**
- Fatal errors in plugin or theme code that a configuration change cannot fix
- Logic errors (wrong output, incorrect calculations)
- Deprecation warnings that require a code update

**When to escalate vs. when to fix:**

| Situation | Action |
|-----------|--------|
| Error in a third-party plugin (not ours) | Report to plugin vendor; check if update available |
| Error in our plugin/theme | Escalate to developer with full error details |
| Error in wp-includes/ (core) | Almost always caused by a plugin; find which one |
| Error introduced after WP/PHP update | Check compatibility matrix; escalate with PHP version info |

**Escalation note template:**
```
DEVELOPER ESCALATION: PHP Code Error

Full error:
[paste complete error with stack trace]

File: [path]
Line: [number]
Trigger: [what action causes it]
PHP version: [X.X]
WordPress version: [X.X.X]
Plugin version: [X.X.X]
Reproducible on staging: [Yes/No/Not tested]
Does deactivating other plugins stop it: [Yes/No — list which ones were active]
```

---

### 4.4 REST API Authentication Issues

**Symptoms:**
- 401 Unauthorized or 403 Forbidden from REST endpoints
- Plugin features that use REST API stop working after user role change
- External integration receives 401

**Triage steps:**
```bash
# Test REST API availability
wp eval 'print_r(rest_url());'
curl -I https://example.com/wp-json/

# Test with authentication
curl -u admin:password https://example.com/wp-json/wc/v3/orders

# Check if REST API is blocked
wp eval 'echo rest_get_url_prefix();'
```

**Common non-developer fixes to try first:**
1. Check if `.htaccess` has REST API blocked: look for rules referencing `wp-json`
2. Check if a security plugin (Wordfence, iThemes Security) is blocking the endpoint
3. Check if `DISABLE_REST_API` constant is set in `wp-config.php`
4. Verify application passwords are enabled (WP 5.6+, may be disabled on some hosts)

**Escalation note:**
```
DEVELOPER ESCALATION: REST API Authentication

Endpoint: [exact URL]
HTTP Method: [GET/POST/PUT/DELETE]
Response code: [401/403/etc.]
Response body: [paste JSON error response]
Authentication method: [application password / JWT / OAuth / cookie]
Plugins interfering: [list security plugins active]
Wordfence/security plugin rules checked: [Yes/No]
REST API test result (unauthenticated): [curl output]
```

---

## 5. Environment-Specific Fixes

### 5.1 WP Engine

**Cache purge:**
- WP Engine dashboard > Environments > your environment > Utilities > Purge All Caches
- Or via SSH: `wp page-cache flush` (WP Engine adds this WP-CLI command)
- Or via WP Engine plugin: WP Admin > WP Engine > General Settings > Purge All Caches button
- Full cache purge API: available via WP Engine User Portal API

**PHP settings location (WP Engine does not use php.ini or .htaccess php_value):**
- WP Engine Dashboard > your environment > PHP version / PHP settings
- Memory limit is configurable in the dashboard (max depends on plan)
- `max_execution_time` can be requested via support ticket
- To check current limits: `wp eval 'echo ini_get("memory_limit");'` via SSH

**Log locations (via SFTP only — SSH opens at `/`):**
```
/tmp/php-errors         — PHP error log (most recent errors)
/var/log/nginx/         — Nginx logs (if accessible on your plan)
```
Access via SFTP: connect to SFTP endpoint provided in WP Engine dashboard > SFTP users.

**WP Engine restrictions:**
- No root SSH access
- Cannot install system packages
- Cannot modify php.ini directly — use dashboard
- Cannot run MySQL directly — use phpMyAdmin via dashboard
- Cannot use `wp-config.php` to set PHP ini values (php_value will be ignored)
- Cannot access Apache/Nginx config files
- Object caching via Redis is available on higher plans — must be enabled in dashboard
- External cron via WP-CLI: `wp cron event run --due-now` (works over SSH)

**WP Engine-specific WP-CLI commands:**
```bash
wp page-cache flush         # flush WP Engine's server-level cache
wp page-cache flush --path=/var/www/html  # specify path
```

---

### 5.2 Kinsta

**Cache purge:**
- MyKinsta Dashboard > Sites > your site > Tools > Clear Cache
- Or via SSH: `wp cache flush` (flushes object cache)
- Kinsta uses Nginx + Redis + a custom page cache (Kinsta Cache MU plugin)
- To flush Kinsta's server cache via API:
  ```bash
  curl -X GET "https://api.kinsta.com/v2/sites/{site_id}/cache/clear" \
    -H "Authorization: Bearer {API_KEY}"
  ```

**PHP settings (Kinsta):**
- MyKinsta > Sites > your site > PHP settings (individual site)
- Or MyKinsta > Sites > your site > Tools > PHP settings for WordPress constants
- Kinsta provides `wp-config.php`-style PHP constants via the dashboard

**Log locations (via SSH or MyKinsta > Sites > Logs):**
```
/www/{site-name}/public/wp-content/debug.log     — WordPress debug log
/var/log/kinsta/                                   — Server logs (if accessible)
```
Via MyKinsta Dashboard > Sites > Logs: shows PHP error log, WordPress debug log, access log

**Kinsta restrictions:**
- No root SSH access
- PHP settings changed via dashboard, not php.ini
- No `.htaccess` (uses Nginx) — use `nginx.conf` rules via support request or MyKinsta > Sites > Tools > Nginx configuration
- Redis object cache is available and can be enabled in MyKinsta > Sites > Tools
- Cannot install system-level packages
- Cloudflare is integrated — CDN cache can be purged via MyKinsta dashboard

**Kinsta SSH connection:**
```bash
ssh {user}@{host} -p {port}
# credentials available in MyKinsta > Sites > SFTP/SSH
```

---

### 5.3 Managed Hosting Restrictions Reference

This table outlines what is and is not possible on common managed hosts. Use before suggesting fixes.

| Fix / Action | WP Engine | Kinsta | Pressable | SiteGround | Cloudways | Shared cPanel |
|---|---|---|---|---|---|---|
| Modify php.ini directly | No (dashboard only) | No (dashboard only) | No | Yes (cPanel PHP Manager) | Yes (PHP.ini tab) | Limited (cPanel) |
| Use .htaccess php_value | No | No (Nginx) | No | Yes (Apache) | Yes (Apache plan) | Yes |
| SSH root access | No | No | No | No | No | No |
| Access Nginx/Apache config | No | Via support | No | Via support | Yes (full access) | No |
| Install system packages | No | No | No | No | Yes (server owner) | No |
| Run MySQL from terminal | No | Via support | No | No | Yes | No |
| Access server error logs | Limited (/tmp) | Via dashboard | Via dashboard | Yes (cPanel) | Yes | Yes (cPanel) |
| Direct Redis CLI access | No | Limited | No | No | Yes | No |
| Custom cron jobs | Yes (SSH) | Yes (SSH) | No | Yes | Yes | Yes (cPanel) |
| Modify wp-config.php | Yes | Yes | Partial | Yes | Yes | Yes |
| Create staging environment | Yes (dashboard) | Yes (dashboard) | Yes | Yes | Manual | Manual |

**When a host restricts a fix:**
1. Find the equivalent dashboard option (almost every restriction has a dashboard equivalent)
2. If no dashboard option: open a support ticket with the host — most managed hosts can apply custom php.ini values on request
3. Document the restriction in the ticket so the developer knows the constraint

---

## Appendix: WP-CLI Quick Reference

```bash
# Core
wp core version
wp core update
wp core verify-checksums     # detect modified core files

# Plugins
wp plugin list
wp plugin activate {slug}
wp plugin deactivate {slug}
wp plugin deactivate --all
wp plugin update {slug}
wp plugin update --all

# Themes
wp theme list
wp theme activate {slug}

# Database
wp db check
wp db repair
wp db optimize
wp db export backup.sql
wp db import backup.sql
wp db query "SELECT ..."

# Cache
wp cache flush
wp rewrite flush
wp rewrite flush --hard

# Options
wp option get siteurl
wp option update siteurl 'https://newsite.com'
wp option get active_plugins

# Users
wp user list
wp user create {login} {email} --role=administrator
wp user update {id} --user_pass='newpassword'

# Cron
wp cron event list
wp cron event run --due-now
wp cron schedule list

# Search-Replace (always backup first)
wp search-replace 'http://old.com' 'https://new.com' --dry-run
wp search-replace 'http://old.com' 'https://new.com' --all-tables
```
