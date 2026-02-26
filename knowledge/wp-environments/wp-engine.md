# WP Engine

**Applies to:** All WP Engine managed WordPress plans (Startup, Professional, Growth, Scale, and legacy plans). Also covers WP Engine's Genesis Framework hosting and headless/Atlas plans where noted.

---

## Environment Overview

WP Engine is a managed WordPress host. Customers do not have cPanel. Instead, all server management is done through the **WP Engine User Portal** (my.wpengine.com). The infrastructure uses a proprietary stack — Apache or Nginx depending on the plan tier — behind WP Engine's own caching layer (EverCache). WP Engine enforces significant restrictions to protect platform stability: certain plugins are blocked, direct `.htaccess` editing is limited, and SSH access is provided only with specific plan tiers.

---

## Accessing Logs in the WP Engine User Portal

### Error Log

1. Log in to **my.wpengine.com**.
2. Select the environment (install) from the dashboard.
3. In the left sidebar, click **Logs**.
4. Select **Error Log** from the dropdown.
5. The log is displayed inline. Use **Download** to get the full file for large logs.

> The error log shown is the PHP/Apache error log. It is the primary log for plugin errors, fatal errors, and PHP warnings.

### Access Log

1. Same path: Portal > Environment > **Logs** > **Access Log**.
2. Access logs show all HTTP requests. Useful for identifying 404 patterns, bot traffic, or unexpected request spikes.

### Transfer Log

Available under the same Logs section. Shows data transfer per request — useful for diagnosing large payload issues.

### Activity Log

Portal > Environment > **Activity Log** shows portal-level actions (cache purges, PHP version changes, deployments). Not the same as PHP error logs but useful for change history.

---

## PHP Version Changes

1. Portal > select the environment > **Overview** tab (or **PHP** in some UI versions).
2. Find **PHP Version** and click **Modify**.
3. Select the desired PHP version from the dropdown.
4. Click **Save**. The change applies within a few minutes; no site downtime.

> WP Engine supports a range of PHP versions but may lag slightly behind the latest minor release. If a specific patch version is required, check WP Engine's documentation for current availability.

> After changing PHP versions, monitor the error log immediately. PHP version changes are a common trigger for fatal errors from incompatible plugins or themes.

---

## EverCache — WP Engine's Built-In Caching

EverCache is WP Engine's server-level full-page cache. It operates independently of any WordPress caching plugin. Understanding EverCache is essential because it can serve stale content even after plugin or theme changes.

### How EverCache Works

- Full-page HTML caching at the server layer.
- Bypasses WordPress entirely for cached pages — PHP is not executed for cached requests.
- Cache is segmented per environment (production, staging, development).
- Logged-in users and WooCommerce cart/checkout pages are excluded from the cache by default.

### Purging EverCache

**Method 1 — From the WP Engine User Portal (recommended for full purge)**
1. Portal > select the environment.
2. Click **Purge All Caches** button (top right of the environment Overview page).
3. Confirm the purge. All cached pages are cleared immediately.

**Method 2 — From the WordPress Admin Dashboard**
1. In wp-admin, look for the **WP Engine** menu item in the top admin bar or left sidebar.
2. Click **Purge All Caches**.
3. This purges EverCache for the current environment.

**Method 3 — WP-CLI (SSH required)**
```bash
wp cache flush
```
Note: `wp cache flush` flushes the WordPress object cache, not EverCache HTML cache. To purge EverCache via WP-CLI, WP Engine provides a custom command:
```bash
wp wpengine-cache flush all
```

### Cache Bypass for Testing

Append `?nocache` to any URL, or send the request with the cookie `wordpress_logged_in_*` set (i.e., be logged in as an admin). Logged-in admin users bypass EverCache automatically.

> Important: When a customer reports "changes aren't showing up," always purge EverCache first before any other troubleshooting step. This is the most common WP Engine support scenario.

---

## What WP Engine Does NOT Allow

### Direct .htaccess Editing

WP Engine does not use a traditional `.htaccess` file in the way shared hosting does. The platform manages server-level redirects and rules through its own configuration layer.

- **Customers cannot directly edit `.htaccess`** to add server directives.
- Redirect rules must be added via: Portal > Environment > **Redirects** (WP Engine's built-in redirect manager), or via WordPress-level redirects (Redirection plugin, which is allowed).
- PHP-level directives normally added to `.htaccess` (e.g., `php_value memory_limit`) do not work — use `wp-config.php` or contact WP Engine support instead.

### Blocked Plugins

WP Engine maintains a list of plugins that are explicitly prohibited on their platform. These plugins are blocked because they conflict with WP Engine's infrastructure, duplicate functionality already provided by WP Engine, or cause stability/security issues.

**Categories of blocked plugins:**
- **Caching plugins** (W3 Total Cache, WP Super Cache, Hyper Cache, etc.) — WP Engine's EverCache replaces these; running a caching plugin alongside EverCache causes conflicts and unpredictable behavior.
- **Security plugins that modify `.htaccess`** or perform server-level actions WP Engine manages internally.
- **Database management plugins** that pose security risks.
- **Backup plugins** that interact with the filesystem in ways that conflict with WP Engine's own backup system.

**Implications for troubleshooting:**
- If a customer reports a plugin "won't install" or "gets deactivated automatically," check WP Engine's prohibited plugin list.
- Do not recommend W3 Total Cache, WP Super Cache, or similar full-page cache plugins on WP Engine — recommend WP Engine's native cache plus an object cache plugin (WP Engine provides Memcached/Redis object caching on eligible plans).
- Verify any plugin recommendation against WP Engine's current prohibited list before suggesting installation.

> Current prohibited plugin list: https://wpengine.com/support/disallowed-plugins/

---

## PHP Memory Limit

WP Engine sets the PHP memory limit at the server level. The default is typically **256M**, which is higher than most shared hosts.

### Checking Current Memory Limit

- Install a plugin like **Health Check & Troubleshooting** (allowed on WP Engine) and check Site Info.
- Or check via `wp-config.php`: adding `define( 'WP_MEMORY_LIMIT', '256M' );` will not exceed the server hard limit.

### Increasing Memory Limit

- **Via wp-config.php**: Add `define( 'WP_MEMORY_LIMIT', '512M' );` — this works if the server allows it.
- **Via WP Engine Support**: If the server hard limit needs to be raised (e.g., for resource-intensive sites), contact WP Engine support. Enterprise/Scale plans can request higher limits.
- **Do not use .htaccess** for memory limit changes on WP Engine (see restrictions above).

---

## Enabling WP_DEBUG on WP Engine

WP Engine's environments are production-hardened by default. `WP_DEBUG` is off and error display is suppressed.

### Method

Edit `wp-config.php` directly (via SFTP or WP Engine's Git deployment):

```php
define( 'WP_DEBUG', true );
define( 'WP_DEBUG_LOG', true );
define( 'WP_DEBUG_DISPLAY', false ); // Never true on production
@ini_set( 'display_errors', 0 );
```

Debug output will write to `wp-content/debug.log`. Access it via SFTP or the WP Engine User Portal > **Logs** > (some plans expose `debug.log` directly; otherwise use SFTP).

> Important: Always set `WP_DEBUG_DISPLAY` to `false` on WP Engine production environments. Never expose errors to visitors. Enable only temporarily for diagnosis, then disable.

### SFTP Access

1. Portal > Environment > **SFTP Users**.
2. Create or retrieve SFTP credentials.
3. Connect using an SFTP client (FileZilla, Cyberduck).
4. Navigate to `wp-content/` to access `wp-config.php` and `debug.log`.

> SSH access is available on Professional plans and above. Check Portal > Environment > **SSH Gateway** for connection details.

---

## WP Engine Staging Environments

WP Engine provides native staging environments on most plans, which is the correct way to test changes before pushing to production.

### Creating a Staging Environment

1. Portal > select the production environment.
2. Click **Copy Environment** (or navigate to the **Staging** tab, depending on the UI version).
3. Choose **Copy to Staging**.
4. WP Engine copies the database and files to a new staging environment (typically at a `wpenginestagingdomain.com` subdomain).
5. Staging is a full independent WordPress install — changes to staging do not affect production.

### Using Staging for Troubleshooting

- Reproduce the issue on staging first to confirm it is not a data or configuration problem.
- Test plugin updates, PHP version changes, and theme changes on staging before applying to production.
- When a customer reports a bug, ask: "Do you have a staging environment? Can you reproduce the issue there?"

### Pushing Staging to Production

1. Portal > staging environment > **Copy to Production**.
2. Options: copy database only, files only, or both.
3. This overwrites production — confirm with the customer before proceeding.

### Development Environment

WP Engine also offers a **Development** environment slot (on eligible plans) separate from staging. Workflow: Development → Staging → Production.

---

## Checklist Modifications for WP Engine

Apply these adjustments when troubleshooting on WP Engine:

### First Steps (Always)
- Purge EverCache before any other testing. Portal > **Purge All Caches**, or wp-admin > WP Engine > Purge All Caches.
- Confirm you are looking at the correct environment (production vs. staging vs. development).
- Check the WP Engine Activity Log for recent changes made through the portal.

### Plugin Conflict Testing
- Standard conflict testing applies (deactivate all, reactivate one by one).
- Use WP Engine's **Health Check & Troubleshooting** plugin for safe conflict testing that does not affect visitors.
- Before recommending any new plugin, verify it is not on WP Engine's prohibited plugin list.
- Do not recommend any caching plugins — EverCache is the caching solution.

### Caching-Specific Issues
- Always rule out EverCache before assuming a PHP/plugin bug.
- Test in an incognito browser window and/or while logged out to see the cached version.
- If a page is correct when logged in but stale when logged out, it is almost certainly a cache issue.

### PHP / Server Configuration
- Do not instruct customers to edit `.htaccess` for server-level changes.
- For memory or execution time increases, try `wp-config.php` first; escalate to WP Engine support if the server hard limit is the constraint.

### Error Log Access
- Direct the customer to Portal > Environment > Logs > Error Log.
- This is faster and more complete than enabling `debug.log` for initial triage.

### When to Escalate to WP Engine Support
- Server-level errors not resolvable through the portal (e.g., 502/503 that are infrastructure-related).
- Memory limit cannot be raised to the required level via `wp-config.php`.
- A plugin the customer needs is on the prohibited list and there is no alternative.
- SSH access needed but the plan does not include it.
- EverCache is not clearing despite multiple purge attempts.
