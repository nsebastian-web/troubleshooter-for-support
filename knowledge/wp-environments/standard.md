# Standard WordPress — cPanel / Shared Hosting

**Applies to:** Hostinger, Bluehost, SiteGround, Namecheap, A2 Hosting, DreamHost, InMotion, GoDaddy Managed WordPress (basic tier), and most generic cPanel shared hosts.

---

## Environment Overview

Standard shared hosting runs WordPress on Apache with cPanel as the server control panel. Multiple customers share the same physical server. Resources (CPU, RAM, disk I/O) are pooled, and the host imposes per-account limits. The customer typically has cPanel access but no root/sudo access to the server.

---

## Accessing debug.log

WordPress writes debug output to `wp-content/debug.log` when `WP_DEBUG_LOG` is enabled in `wp-config.php`.

### Via cPanel File Manager

1. Log in to cPanel (usually at `yourdomain.com/cpanel` or via the host's client area).
2. Open **File Manager**.
3. Navigate to `public_html/wp-content/` (or whatever the WordPress root is — some installs live in a subdirectory).
4. Look for `debug.log`. If it does not exist, debug logging may not be enabled yet.
5. Right-click the file and choose **View** or **Edit** to read its contents.

### Via FTP / SFTP

1. Connect using an FTP client (FileZilla, Cyberduck, WinSCP).
   - Host: your domain or server IP
   - Protocol: SFTP preferred; plain FTP if SFTP is unavailable
   - Credentials: cPanel username and password, or a dedicated FTP account from cPanel > FTP Accounts
2. Navigate to `public_html/wp-content/`.
3. Download `debug.log` and open it locally.

### Enabling debug.log (if not yet active)

Add or confirm these lines in `wp-config.php` (above the `/* That's all, stop editing! */` line):

```php
define( 'WP_DEBUG', true );
define( 'WP_DEBUG_LOG', true );
define( 'WP_DEBUG_DISPLAY', false ); // Keep errors out of the browser
@ini_set( 'display_errors', 0 );
```

> On some shared hosts, `WP_DEBUG_DISPLAY` must be explicitly set to `false` to prevent errors from leaking to visitors.

---

## PHP Version Settings

### Checking the Current PHP Version

- In cPanel, look for **MultiPHP Manager** (most hosts) or **PHP Selector** (CloudLinux/LiteSpeed hosts such as A2 and Namecheap).
- The current PHP version is shown next to each domain.

### Changing PHP Version via MultiPHP Manager

1. cPanel > **MultiPHP Manager**.
2. Check the box next to the relevant domain.
3. Select the target PHP version from the dropdown.
4. Click **Apply**.

### PHP Version via PHP Selector (CloudLinux)

1. cPanel > **Select PHP Version** (or **PHP Selector**).
2. Choose the desired version.
3. Click **Set as current**.
4. Extensions and `php.ini` directives are configurable on the same screen.

> Note: Some budget shared hosts limit available PHP versions. If a required version is not listed, the customer must contact their host or upgrade their plan.

---

## Increasing PHP Memory Limit

Try these methods in order. Use whichever the host permits — some lock down `php.ini` modifications.

### Method 1 — php.ini (preferred on cPanel)

1. In cPanel File Manager, navigate to the WordPress root directory (e.g., `public_html/`).
2. Create or edit a file named `php.ini` in that directory.
3. Add:
   ```ini
   memory_limit = 256M
   ```
4. Save. No server restart needed on most shared hosts.

Some hosts require `php.ini` to live in the same directory as the PHP file being executed. If the root-level `php.ini` does not work, also place a copy in `public_html/wp-admin/`.

### Method 2 — .htaccess

Add the following to `.htaccess` in the WordPress root:

```apache
php_value memory_limit 256M
```

> This works only on Apache with `mod_php`. It will cause a 500 error on hosts running PHP-FPM or LiteSpeed — remove it immediately if that happens.

### Method 3 — wp-config.php

Add before `/* That's all, stop editing! */`:

```php
define( 'WP_MEMORY_LIMIT', '256M' );
define( 'WP_MAX_MEMORY_LIMIT', '256M' ); // For wp-admin operations
```

> This works only if PHP itself allows WordPress to raise the limit. If the server hard-limits memory below this value, `wp-config.php` alone cannot override it.

### Verifying the Change

Create a temporary file `phpinfo.php` in the WordPress root with the content `<?php phpinfo(); ?>`, visit it in a browser, search for `memory_limit`, then delete the file.

---

## Accessing Error Logs

### cPanel Error Logs

1. cPanel > **Errors** (in the Metrics section).
2. Displays the last 300 lines of the Apache error log for your account.
3. For full logs, go to cPanel > **Raw Access** and download compressed logs.

### Per-Directory Error Logs (via .htaccess)

Some hosts write per-domain or per-directory error logs. Check:
- `public_html/error_log` (common default location created automatically by Apache)
- `~/logs/` or `~/error_logs/` in the home directory

These can be accessed via File Manager or FTP.

### PHP Error Log Location

If a custom `php.ini` specifies an error log path, check that path. Otherwise, PHP errors typically go to the same Apache error log visible in cPanel Errors.

---

## Common Restrictions on Shared Hosting

| Restriction | Implication for Troubleshooting |
|---|---|
| No SSH/root access | Cannot run WP-CLI directly (some hosts offer limited SSH; verify before suggesting CLI commands) |
| PHP execution time limit (often 30–60s) | Long-running operations (imports, bulk updates) may time out; increase `max_execution_time` in `php.ini` |
| Upload file size limit (often 32–64 MB) | Large plugin/theme uploads may fail; increase `upload_max_filesize` and `post_max_size` |
| Shared IP address | Rare but relevant for SSL/email deliverability issues |
| Restrictive `open_basedir` | PHP cannot read files outside the account's home directory — affects some backup and migration plugins |
| Disabled PHP functions | Some hosts disable `exec()`, `shell_exec()`, `proc_open()` — certain plugins require these |
| ModSecurity / WAF rules | Can block legitimate requests; host must whitelist rules or the customer must disable the offending rule from cPanel > ModSecurity |
| No `.htaccess` in subdirectories | Some shared hosts ignore per-directory `.htaccess` files outside `public_html` |
| Inode limits | Shared hosts cap the number of files; caches with many small files can hit this limit |

---

## Checklist Modifications for This Environment

When running the standard troubleshooting checklist on a shared hosting environment, apply these adjustments:

### Before You Begin
- Confirm the customer has cPanel access (or at minimum FTP access).
- Ask for the hosting provider name — behavior varies significantly between hosts.
- Verify PHP version in cPanel before assuming what's running.

### Plugin Conflict Testing
- Standard process applies (deactivate all, reactivate one by one).
- If the customer cannot access wp-admin, use cPanel File Manager to rename `wp-content/plugins/` to `wp-content/plugins-disabled/` — this deactivates all plugins without database access.

### Caching
- Check for host-level caching (SiteGround has SG Optimizer, Hostinger has LiteSpeed Cache). Purge host cache in addition to plugin cache.
- Some shared hosts cache aggressively at the server level and have a cPanel or client-portal cache-purge button.

### File Permissions
- WordPress files: 644; directories: 755. Shared hosting defaults are usually correct but can drift after migrations.
- Check via cPanel File Manager > right-click > Change Permissions.

### Database Access
- Use cPanel > **phpMyAdmin** for direct database inspection.
- Note the database host — on shared hosting it is almost always `localhost` but some hosts use a socket or named host.

### When to Escalate to the Host
- Errors referencing server configuration the customer cannot change (e.g., `open_basedir restriction`, disabled PHP functions, ModSecurity rule blocks).
- Memory limit stuck below 64M despite all three methods being applied.
- PHP version not available in MultiPHP Manager.
- Server-level 500 errors not explained by WordPress or plugin code.
