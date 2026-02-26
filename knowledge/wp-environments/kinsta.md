# Kinsta

**Applies to:** All Kinsta managed WordPress plans (Starter through Enterprise). Also applies to Kinsta's Application Hosting and Database Hosting where noted.

---

## Environment Overview

Kinsta is a premium managed WordPress host running on **Google Cloud Platform** infrastructure. Every site gets its own isolated container — there is no resource sharing with other customers. Kinsta uses **Nginx** as the web server (not Apache), which has significant implications for troubleshooting. Server-level caching is handled by Kinsta's built-in **full-page cache** (powered by Nginx's FastCGI cache). All management is done through the **MyKinsta dashboard** (my.kinsta.com). SSH and WP-CLI are available on all plans.

---

## MyKinsta Dashboard — Log Access

### Accessing Error Logs

1. Log in to **my.kinsta.com**.
2. In the left sidebar, select **WordPress Sites** (or **Sites**).
3. Click on the site name.
4. In the site menu, click **Logs**.
5. Available log types from the dropdown:
   - **Error log** — PHP errors, fatal errors, warnings, notices
   - **Access log** — All HTTP requests
   - **Kinsta MU Plugin log** — Activity from Kinsta's must-use plugin

6. Logs are displayed inline. Use the **Download** button to retrieve the full log file for large output.

> The error log is the primary diagnostic tool. For PHP fatals and plugin errors, start here before enabling `WP_DEBUG`.

### Log Retention

Kinsta retains logs for a limited period (typically 24 hours of recent activity for inline viewing). For longer-term log analysis, download the log files regularly or use SSH to access them directly (see below).

### Accessing Logs via SSH

Kinsta provides SSH access on all plans.

1. MyKinsta > site > **Info** tab > copy **SSH** connection string.
2. Connect: `ssh username@hostname -p port`
3. Log files are located at:
   - `/www/sitename/public/wp-content/debug.log` (if WP_DEBUG_LOG is enabled)
   - Kinsta's server error logs are accessible via the portal; raw server-level logs (Nginx access/error) are managed by Kinsta and not directly accessible in the filesystem.

---

## Kinsta's Nginx Server — Implications for Troubleshooting

Kinsta runs **Nginx**, not Apache. This is one of the most important environment differences to understand.

### What This Means

| Apache Behavior | Kinsta / Nginx Behavior |
|---|---|
| `.htaccess` files are read and applied per-directory | `.htaccess` files are **ignored entirely** — Nginx does not read them |
| `php_value` and `php_flag` directives in `.htaccess` work | These directives cause no effect (and no error — they are silently ignored) |
| Per-directory PHP configuration via `.htaccess` | PHP configuration must be changed via `wp-config.php` or by contacting Kinsta |
| `mod_rewrite` handles WordPress permalinks | Nginx handles rewrites via its own `try_files` configuration managed by Kinsta |

### Practical Troubleshooting Implications

- **Never instruct a Kinsta customer to add rules to `.htaccess`.** The file may exist (WordPress creates it), but Nginx ignores it. Changes there will have no effect and may confuse further troubleshooting.
- **Custom redirect rules** cannot be added via `.htaccess`. Use: MyKinsta > site > **Redirects** tool, or a WordPress-level redirect plugin (e.g., Redirection).
- **WordPress permalink settings** still work — Kinsta pre-configures Nginx with the correct `try_files` directive for WordPress rewrites.
- **Password-protecting a directory** cannot be done via `.htaccess` — use Kinsta's built-in **Password Protection** feature (MyKinsta > site > Tools > Password Protection).
- **Custom Nginx rules** (for advanced rewrite or header configurations) require submitting a request to Kinsta support. Customers cannot edit Nginx configuration directly.

---

## Kinsta Server-Side Caching

Kinsta uses a **full-page cache** built on Nginx's FastCGI caching. This cache operates at the server level, before WordPress loads.

### How Kinsta's Cache Works

- Cached HTML responses are served directly by Nginx — PHP and WordPress are not invoked for cache hits.
- Cache is per-environment (each environment has its own cache: live, staging, development).
- Logged-in users bypass the cache automatically.
- WooCommerce cart, checkout, and account pages are excluded from cache by default.
- The **Kinsta MU Plugin** (installed automatically on all Kinsta sites) manages cache purging from within WordPress.

### Purging the Cache from MyKinsta

1. MyKinsta > select site > **Tools** tab.
2. Click **Clear Cache** under the Cache section.
3. The full-page cache is flushed immediately.

Alternatively, from the site dashboard: there is a **Clear Cache** button in the quick-action area at the top of the site overview.

### Purging the Cache from WP Admin

The Kinsta MU Plugin adds a **Kinsta Cache** panel to the WordPress admin bar and the dashboard.

1. In wp-admin, click **Kinsta Cache** in the top admin bar.
2. Select **Purge All Caches**.
3. This clears the full-page Nginx cache for the site.

> Important: When a customer reports stale content or changes not appearing, always purge the Kinsta cache first. This is the most common Kinsta-specific support scenario.

### Cache Bypass for Testing

- Test in an incognito window while logged out to see the cached version.
- Append `?kinsta-cache-bust=1` (unofficial but sometimes effective) — however, the most reliable method is to purge from MyKinsta.
- Being logged in as any WordPress user bypasses the full-page cache.

---

## PHP Version Changes in MyKinsta

1. MyKinsta > select site > **Tools** tab.
2. Under **PHP Engine**, click **Modify**.
3. Select the desired PHP version.
4. Click **Modify PHP Version**.
5. The change applies within seconds; the site remains available.

> After a PHP version change, check the error log immediately via MyKinsta > Logs > Error Log. PHP version changes frequently surface incompatible plugins or deprecated function usage.

> Kinsta typically offers PHP versions from the current stable through recent legacy versions. PHP versions that have reached end-of-life may be removed from the list.

---

## Kinsta DevKinsta for Local Testing

**DevKinsta** is Kinsta's free local WordPress development environment. It is the recommended tool for reproducing Kinsta-environment issues locally.

### What DevKinsta Provides

- Local WordPress environment that mirrors Kinsta's server stack (Nginx, PHP versions matching Kinsta, MySQL).
- One-click push/pull between local DevKinsta and live/staging Kinsta environments.
- Built-in MailHog for local email testing.
- PHP version selector matching Kinsta's available versions.
- Adminer (phpMyAdmin alternative) for local database access.

### Using DevKinsta for Troubleshooting

1. Customer downloads DevKinsta from kinsta.com/devkinsta/.
2. In DevKinsta, click **Pull from Kinsta** and authenticate with MyKinsta credentials.
3. Select the site and environment to pull.
4. DevKinsta creates an exact local copy including database and files.
5. Reproduce and isolate the issue locally without risk to the live site.
6. Push changes back to Kinsta staging (not directly to production).

> DevKinsta is especially useful for: PHP version compatibility testing, plugin conflict isolation, and database-level debugging using Adminer.

---

## Kinsta's Restricted Plugins

Kinsta blocks certain plugins that conflict with their infrastructure, duplicate built-in Kinsta functionality, or cause performance/stability problems.

### Categories of Blocked Plugins

**Caching plugins** — Kinsta's Nginx full-page cache makes these redundant and conflicting:
- W3 Total Cache
- WP Super Cache
- WP Rocket (full-page caching component conflicts; WP Rocket can be used with its Kinsta compatibility mode, but the page caching feature should be disabled)
- WP Fastest Cache
- Hyper Cache
- Cache Enabler

**Backup plugins** — Kinsta provides automatic daily backups; these plugins strain server resources:
- BackupBuddy (resource-intensive)
- Duplicator (can cause issues; Kinsta recommends alternatives)

**Security plugins that modify server configuration:**
- Certain features of Wordfence and iThemes Security that attempt to modify Nginx config via `.htaccess` will not function (the `.htaccess` modifications are silently ignored; the plugin itself can be installed but server-level rules will not apply).

### Implications for Troubleshooting

- If a customer says a caching plugin is not working on Kinsta — it is likely blocked or its page caching feature is incompatible. Advise using Kinsta's native cache instead.
- Do not recommend enabling page caching in WP Rocket on Kinsta without enabling Kinsta compatibility mode.
- Verify any plugin recommendation against Kinsta's prohibited plugin list.

> Current prohibited plugin list: https://kinsta.com/knowledgebase/banned-plugins/

---

## How to Enable WP_DEBUG on Kinsta

Kinsta runs in production-hardened mode by default. `WP_DEBUG` is disabled and errors are not displayed to visitors.

### Method 1 — Via wp-config.php (SSH or SFTP)

Connect via SSH (preferred) or SFTP:
- MyKinsta > site > **Info** tab > SSH / SFTP credentials

Edit `wp-config.php`:

```php
define( 'WP_DEBUG', true );
define( 'WP_DEBUG_LOG', true );
define( 'WP_DEBUG_DISPLAY', false ); // Never true on production
@ini_set( 'display_errors', 0 );
```

The debug log writes to `wp-content/debug.log`. Access it via SSH:
```bash
tail -f /www/sitename/public/wp-content/debug.log
```

Or via SFTP, navigate to `wp-content/` and download `debug.log`.

Or via MyKinsta > Logs — on some plan levels the Logs section will show `debug.log` alongside the server error log.

### Method 2 — MyKinsta Environment Variables (Advanced)

Kinsta supports setting environment variables that are injected at the server level. This is an alternative for setting PHP configuration without editing `wp-config.php`. Contact Kinsta support or check MyKinsta > site > **Environment variables** for current capabilities.

> Always disable `WP_DEBUG` and `WP_DEBUG_LOG` when troubleshooting is complete. Leave debug mode on indefinitely only on staging, never on production.

---

## Checklist Modifications for Kinsta

Apply these adjustments when troubleshooting on Kinsta:

### First Steps (Always)
- Purge Kinsta's full-page cache before any other testing. MyKinsta > site > Tools > Clear Cache.
- Confirm the correct environment (live vs. staging vs. development).
- Check MyKinsta > Logs > Error Log before enabling WP_DEBUG — server errors are often captured there already.

### Plugin Conflict Testing
- Standard conflict testing applies (deactivate all, reactivate one by one).
- Use the **Health Check & Troubleshooting** plugin for visitor-safe conflict testing.
- Before recommending any caching plugin, verify it is compatible with Kinsta (no full-page caching plugins).
- Confirm any recommended plugin is not on Kinsta's prohibited list.

### Server Configuration Issues
- Do not instruct the customer to edit `.htaccess` for any purpose — it is ignored by Nginx.
- For redirect rules: use MyKinsta > site > Redirects, or the Redirection plugin.
- For password protection: use MyKinsta > site > Tools > Password Protection.
- For custom Nginx rules (advanced cases): advise the customer to open a support ticket with Kinsta.

### PHP Configuration
- PHP version: MyKinsta > site > Tools > Modify PHP Engine.
- Memory limit: Kinsta typically sets this at 256M or higher. Increase via `wp-config.php` (`define( 'WP_MEMORY_LIMIT', '512M' );`). If the server hard limit blocks this, contact Kinsta support.
- Execution time and other PHP directives: use `wp-config.php` where possible (`ini_set()`); otherwise contact Kinsta support.

### Local Reproduction
- When a bug is environment-specific and cannot be reproduced elsewhere, recommend pulling the site into DevKinsta for safe local debugging.
- DevKinsta's Nginx stack closely mirrors Kinsta production — issues that appear only on Kinsta (not on other hosts) are often Nginx-related.

### Database Access
- Use MyKinsta > site > **Info** > Database credentials, then connect via an SSH tunnel using a client like TablePlus or Sequel Pro.
- Or use the Adminer link available through DevKinsta for the local copy.

### When to Escalate to Kinsta Support
- Custom Nginx configuration needed (rewrites, headers, rate limiting).
- Memory or PHP limits cannot be raised via `wp-config.php`.
- A plugin the customer needs is on Kinsta's prohibited list with no viable alternative.
- Infrastructure-level errors (502/504 that are not caused by PHP timeouts or plugin code).
- Automated backup restoration needed (MyKinsta > site > Backups > Restore).
