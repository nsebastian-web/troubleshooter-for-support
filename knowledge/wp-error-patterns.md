# WordPress Error Pattern Library

**Plugin:** Troubleshooter for Support
**Version:** 1.0
**Purpose:** Match error strings from debug.log, browser console, or server logs against known patterns. For each match, follow the Immediate Action and Permanent Fix instructions. Cross-reference with wp-troubleshooting-checklist.md for the corresponding checkpoint.

---

## How to Use This Library

1. Copy the error text from the debug log, browser console, or server error log.
2. Search this document for a matching pattern string or keyword.
3. Read the explanation, cause(s), severity, and action steps.
4. Apply the Immediate Action to restore functionality, then apply the Permanent Fix.
5. If no pattern matches, escalate to a developer with the full log context.

**Severity Levels:**
- **Critical** — Site is down or data is at risk. Act immediately.
- **High** — Major feature is broken; affects all users or core functionality.
- **Medium** — Feature partially broken; workaround exists or affects a subset of users.
- **Low** — Does not block functionality; technical debt or future-risk issue.

---

## Section 1: PHP Fatal Errors

---

### Pattern 1.1

**Error String:**
```
PHP Fatal error: Allowed memory size of X bytes exhausted (tried to allocate Y bytes) in /path/to/file.php on line N
```

**Plain English:** PHP ran out of memory trying to execute a script. The process was killed.

**Most Likely Causes:**
1. Memory limit set too low for the operation (backup, import, image processing).
2. A plugin has a memory leak (allocating objects without releasing them).
3. Extremely large `wp_options` autoload payload loading on every request.
4. A plugin is loading an entire dataset into memory instead of paginating.

**Severity:** Critical (causes WSOD or failed operation)

**Immediate Action:** Increase `WP_MEMORY_LIMIT` in `wp-config.php` to 256M or 512M. See Checklist Checkpoint 8.

**Permanent Fix Category:** Configuration change (hosting) + Plugin optimization (code review if it's a memory leak).

**Component:** Plugin (most common) / Server configuration

---

### Pattern 1.2

**Error String:**
```
PHP Fatal error: Uncaught Error: Call to undefined function plugin_name_function() in /path/to/file.php on line N
```

**Plain English:** A function was called that does not exist. The plugin or a dependency wasn't loaded when this code ran.

**Most Likely Causes:**
1. Plugin dependency (another plugin) is not active.
2. Load order issue — this code runs before the plugin that defines the function is loaded.
3. Plugin file was partially uploaded (corrupt installation).
4. Conditional include failed silently and the function was never defined.

**Severity:** High

**Immediate Action:** Check whether the function exists in the codebase (`grep -r "function plugin_name_function"` in the plugins directory). Deactivate and reactivate all related plugins.

**Permanent Fix Category:** Dependency management / Plugin reinstall / Code fix (add existence check `if (function_exists(...))`).

**Component:** Plugin

---

### Pattern 1.3

**Error String:**
```
PHP Fatal error: Uncaught Error: Call to a member function method_name() on null in /path/to/file.php on line N
```

**Plain English:** Code tried to call a method on an object, but that object was `null` (never instantiated or failed to initialize).

**Most Likely Causes:**
1. A plugin's initialization failed (e.g., couldn't connect to an API, couldn't read a config file).
2. WordPress object (`$post`, `$wpdb`, `$current_user`) used outside of its valid context.
3. Plugin was updated and removed a class or changed a class name, but another plugin still references the old name.
4. Race condition — object accessed before `init` hook fires.

**Severity:** High

**Immediate Action:** Identify the file and line. Check Checkpoint 5 (plugin conflict). Try deactivating plugins one by one.

**Permanent Fix Category:** Code fix (null check before method call) / Plugin update / Plugin conflict resolution.

**Component:** Plugin (most common) / Theme

---

### Pattern 1.4

**Error String:**
```
PHP Fatal error: Uncaught TypeError: Argument 1 passed to function_name() must be of type string, null given in /path/to/file.php
```

or (PHP 8.x):
```
PHP Fatal error: Uncaught TypeError: function_name(): Argument #1 ($param) must be of type string, null given
```

**Plain English:** A function received the wrong data type as an argument. PHP 8.0+ enforces strict type checking.

**Most Likely Causes:**
1. Plugin was written for PHP 7.x and not updated for PHP 8.x strict types.
2. A database value or option that the function expects to be a string returned `null`.
3. Another plugin or theme is passing incorrect data to a filter/action.

**Severity:** High

**Immediate Action:** Check PHP version (Checklist Checkpoint 2). Check if a plugin update is available that addresses PHP 8.x compatibility.

**Permanent Fix Category:** PHP version alignment / Plugin update / Code fix (add null coalescing `??` or type check).

**Component:** Plugin / Theme

---

### Pattern 1.5

**Error String:**
```
PHP Fatal error: Cannot redeclare function_name() (previously declared in /path/to/file.php:N) in /path/to/other-file.php on line N
```

**Plain English:** Two different plugins or files defined a function with the same name. PHP does not allow duplicate function names.

**Most Likely Causes:**
1. Two plugins with overlapping codebases (e.g., a plugin bundling a library that another plugin also bundles).
2. A plugin was manually copied into the plugins folder and a second version was also installed.
3. A plugin defines a function without the standard `if (!function_exists(...))` guard.

**Severity:** Critical (causes WSOD)

**Immediate Action:** Identify both file paths mentioned in the error. Determine which plugin owns each file. Deactivate the plugin mentioned in the second path (the one that redeclares).

**Permanent Fix Category:** Plugin conflict resolution / Plugin deduplication / Code fix (add `function_exists` guard).

**Component:** Plugin

---

### Pattern 1.6

**Error String:**
```
PHP Fatal error: Maximum execution time of N seconds exceeded in /path/to/file.php on line N
```

**Plain English:** A PHP script ran for longer than the allowed `max_execution_time` setting and was forcibly terminated.

**Most Likely Causes:**
1. Backup or import job processing more data than can complete within the time limit.
2. An external HTTP request (API call) that never responded, hanging the process.
3. A loop iterating over an unexpectedly large dataset.
4. Slow database queries accumulating execution time.

**Severity:** High (fails the operation silently from user's perspective)

**Immediate Action:** Increase `max_execution_time` in `php.ini` or via `.htaccess` (`php_value max_execution_time 300`). For `[SHARED]` hosts, contact support or use chunked processing if the plugin supports it.

**Permanent Fix Category:** Configuration change / Plugin setting (batch size) / Server optimization.

**Component:** Plugin (backup, import, export) / Server configuration

---

### Pattern 1.7

**Error String:**
```
PHP Fatal error: Uncaught Error: Class 'ClassName' not found in /path/to/file.php on line N
```

**Plain English:** Code tried to instantiate or use a class that was never loaded.

**Most Likely Causes:**
1. Autoloader not registered (composer autoload not included).
2. A plugin's class file was not installed (partial upload).
3. Plugin dependency not active.
4. Namespace mismatch after a plugin update changed class names.

**Severity:** High

**Immediate Action:** Deactivate and reactivate the plugin to re-trigger autoloader registration. Reinstall the plugin if the class file is missing from disk.

**Permanent Fix Category:** Plugin reinstall / Dependency activation / Code fix.

**Component:** Plugin

---

### Pattern 1.8

**Error String:**
```
PHP Fatal error: Uncaught Error: Undefined constant "CONSTANT_NAME" in /path/to/file.php on line N
```

**Plain English:** Code referenced a PHP constant that was never defined.

**Most Likely Causes:**
1. The plugin that defines the constant is not active.
2. `wp-config.php` is missing a required constant for a plugin.
3. A constant was removed in a newer version of a plugin but older code still references it.

**Severity:** High

**Immediate Action:** Search `wp-config.php` and the plugin's main file for `define('CONSTANT_NAME')`. If missing, add it or activate the plugin that defines it.

**Permanent Fix Category:** Configuration / Dependency management.

**Component:** Plugin / Configuration

---

## Section 2: WordPress-Specific Errors

---

### Pattern 2.1

**Error String:**
```
Warning: Cannot modify header information - headers already sent by (output started at /path/to/file.php:N) in /path/to/wp-includes/pluggable.php on line N
```

**Plain English:** A plugin or theme output text or whitespace before WordPress sent its HTTP headers. This breaks redirects, login, and cookie setting.

**Most Likely Causes:**
1. A plugin file has whitespace, a BOM character, or `echo` output before `<?php`.
2. A `functions.php` file has a UTF-8 BOM at the beginning.
3. A plugin is using `echo` or `print` outside of proper WordPress output hooks.
4. A rogue `?>` closing tag followed by whitespace in a plugin file.

**Severity:** High

**Immediate Action:** Check the file mentioned in parentheses `(output started at ...)`. Open that file and look for any character before the opening `<?php` tag, or any output statement before `wp_head()` fires.

**Permanent Fix Category:** Code fix (remove premature output / BOM). Use a hex editor to check for BOM.

**Component:** Plugin / Theme

---

### Pattern 2.2

**Error String:**
```
PHP Warning: session_start(): Cannot start session when headers already sent in /path/to/file.php on line N
```

**Plain English:** A plugin tried to start a PHP session after output had already been sent to the browser.

**Most Likely Causes:**
1. Same root cause as Pattern 2.1 — premature output from another file.
2. A plugin incorrectly uses PHP native sessions instead of WordPress transients/cookies.

**Severity:** Medium

**Immediate Action:** Trace back to the source of premature output (Pattern 2.1 approach). The session warning is secondary.

**Permanent Fix Category:** Code fix. WordPress best practice: do not use `session_start()` in WordPress plugins.

**Component:** Plugin

---

### Pattern 2.3

**Error String (debug.log):**
```
PHP Fatal error: [any error] in /path/to/wp-includes/ or /path/to/wp-content/themes/active-theme/
```
Combined with: White Screen of Death (blank white page on frontend or admin)

**Plain English:** The White Screen of Death (WSOD). A fatal PHP error killed the page render before any HTML was output, and `WP_DEBUG_DISPLAY` is `false`.

**Most Likely Causes:**
1. A plugin or theme has a fatal PHP error (see patterns in Section 1).
2. A WordPress core file is corrupt or was partially updated.
3. Memory exhaustion (Pattern 1.1).
4. A conflicting plugin (Checkpoint 5).

**Severity:** Critical

**Immediate Action:**
1. Enable `WP_DEBUG` and `WP_DEBUG_LOG` in `wp-config.php`.
2. Read the debug log. The first fatal error is the cause.
3. If the error is in a plugin file, deactivate that plugin via FTP/SSH (rename the plugin folder) or via WP-CLI: `wp plugin deactivate <slug>`.

**Permanent Fix Category:** Determined by the specific fatal error found in the log.

**Component:** Plugin (most common) / Theme / WordPress core

---

### Pattern 2.4

**Error String:**
```
The site is experiencing technical difficulties. Please check your site admin email inbox for instructions.
```

**Plain English:** WordPress's fatal error handler caught an error in a plugin or theme that caused a critical failure. WordPress shows this friendlier message instead of the raw WSOD.

**Most Likely Causes:**
1. Same as WSOD (Pattern 2.3) — a PHP fatal in a plugin or theme.
2. Recent plugin or WordPress update introduced a fatal error.

**Severity:** Critical

**Immediate Action:**
1. Check the admin email for a "Your site is experiencing a technical issue" email — it contains the file and line of the error.
2. Enable debug logging and read `debug.log`.
3. Use the recovery URL sent in the email to disable the plugin.

**Permanent Fix Category:** As per the specific error. Update or rollback the plugin.

**Component:** Plugin / Theme

---

### Pattern 2.5

**Error String:**
```
Warning: require(/path/to/wp-blog-header.php): failed to open stream: No such file or directory
```

**Plain English:** A file that another file depends on does not exist at the expected path.

**Most Likely Causes:**
1. WordPress was moved and the paths in the database or config don't match the filesystem.
2. A corrupt or incomplete installation.
3. A symlinked environment where absolute paths break.

**Severity:** Critical

**Immediate Action:** Verify that WordPress files exist at the path in the error. Check `wp-config.php` for correct `ABSPATH`. Check `siteurl` and `home` options in the database: `wp option get siteurl; wp option get home`.

**Permanent Fix Category:** Migration fix / Path configuration.

**Component:** WordPress core / Server configuration

---

## Section 3: Database Errors

---

### Pattern 3.1

**Error String:**
```
WordPress database error Table './dbname/wp_tablename' is marked as crashed and should be repaired for query ...
```

**Plain English:** A MySQL/MariaDB table is corrupted — typically caused by an unclean server shutdown, disk error, or a process that was killed mid-write.

**Most Likely Causes:**
1. Server crash or power failure during a write operation.
2. Disk I/O error.
3. MySQL killed during a large query.

**Severity:** Critical (data at risk)

**Immediate Action:**
```sql
REPAIR TABLE wp_tablename;
```
Or via WP-CLI: `wp db repair`

**Permanent Fix Category:** Database repair + review server/disk health.

**Component:** Database / Server

---

### Pattern 3.2

**Error String:**
```
WordPress database error: [Lost connection to MySQL server during query]
```

**Plain English:** The connection to the MySQL server was dropped mid-query. The query did not complete.

**Most Likely Causes:**
1. MySQL's `wait_timeout` is too short — server dropped idle connections.
2. Database server is under heavy load.
3. Network instability between web server and DB server (remote DB setups).
4. A query returned so much data that it exceeded `max_allowed_packet`.

**Severity:** High

**Immediate Action:** Retry the operation. If it happens consistently during a specific operation (e.g., export), increase `max_allowed_packet` and `wait_timeout` in MySQL config.

**Permanent Fix Category:** MySQL configuration (`wait_timeout`, `max_allowed_packet`, `net_read_timeout`).

**Component:** Database / Server

---

### Pattern 3.3

**Error String:**
```
WordPress database error: [Too many connections]
```

**Plain English:** MySQL has reached its maximum number of simultaneous connections. New connections are being refused.

**Most Likely Causes:**
1. High traffic site with persistent connections not being closed.
2. A plugin opening multiple DB connections without closing them.
3. `max_connections` set too low for the server's traffic.
4. A runaway process (backup, cron) opening many connections.

**Severity:** Critical (site down for all users)

**Immediate Action:** Kill idle MySQL connections via: `SHOW PROCESSLIST;` then `KILL <id>;`. Restart MySQL if necessary.

**Permanent Fix Category:** Increase `max_connections` in MySQL config + identify and fix the connection leak.

**Component:** Database / Plugin

---

### Pattern 3.4

**Error String:**
```
WordPress database error: [Table 'dbname.wp_tablename' doesn't exist]
```

**Plain English:** A plugin is querying a database table that was never created. The table is missing.

**Most Likely Causes:**
1. Plugin activated but its `register_activation_hook` didn't fire (common on multisite or when activating via FTP).
2. Plugin was installed via staging and the table wasn't migrated to production.
3. The user manually deleted the table.
4. Plugin version requires a DB upgrade that hasn't run.

**Severity:** High

**Immediate Action:** Deactivate and reactivate the plugin. If the plugin has a "database repair" or "tools" page, use it. Check Checklist Checkpoint 14.

**Permanent Fix Category:** Plugin reinstall / DB migration / Manual table creation using the plugin's schema.

**Component:** Plugin / Database

---

### Pattern 3.5

**Error String:**
```
WordPress database error: [Deadlock found when trying to get lock; try restarting transaction]
```

**Plain English:** Two database processes were waiting for each other to release locks, causing a stalemate. MySQL broke the deadlock by rolling back one transaction.

**Most Likely Causes:**
1. A plugin performing concurrent writes to the same table (e.g., two simultaneous cron events writing to `wp_options`).
2. Heavy traffic hitting the same table write simultaneously.
3. A plugin not using proper InnoDB transaction handling.

**Severity:** Medium (usually transient; becomes High if recurring)

**Immediate Action:** If isolated occurrence, no action needed. If recurring, identify the plugin and check for an update that fixes the deadlock.

**Permanent Fix Category:** Plugin update / Code fix (proper transaction locking order).

**Component:** Plugin / Database

---

### Pattern 3.6

**Error String:**
```
Error establishing a database connection
```

**Plain English:** WordPress cannot connect to the MySQL database at all. The entire site is down.

**Most Likely Causes:**
1. Incorrect database credentials in `wp-config.php` (wrong DB name, user, password, or host).
2. MySQL service is stopped on the server.
3. MySQL is running but the database user lacks privileges.
4. `max_connections` reached (see Pattern 3.3).
5. After a migration: credentials were not updated.

**Severity:** Critical (site completely down)

**Immediate Action:**
1. Verify `wp-config.php`: `DB_NAME`, `DB_USER`, `DB_PASSWORD`, `DB_HOST`.
2. Test connection: `mysql -u DB_USER -p -h DB_HOST DB_NAME`
3. Check if MySQL is running: `sudo service mysql status`

**Permanent Fix Category:** Credential correction / Service restart / Privilege grant.

**Component:** Database / Server / Configuration

---

### Pattern 3.7

**Error String:**
```
WordPress database error: [Duplicate entry 'value' for key 'PRIMARY']
```

**Plain English:** A plugin tried to insert a record with a primary key that already exists. The insert was rejected.

**Most Likely Causes:**
1. Auto-increment counter is out of sync (after a table restore or migration).
2. A plugin attempting to re-insert already existing data without checking first.
3. A plugin has a bug where it inserts on every request instead of using `INSERT IGNORE` or `ON DUPLICATE KEY UPDATE`.

**Severity:** Medium

**Immediate Action:** Identify which plugin/table is involved. Check the plugin's known issues. Fix the auto-increment: `ALTER TABLE wp_tablename AUTO_INCREMENT = (SELECT MAX(id)+1 FROM wp_tablename);`

**Permanent Fix Category:** Code fix / DB repair.

**Component:** Plugin / Database

---

## Section 4: Plugin Conflict Symptoms

---

### Pattern 4.1

**Error String (browser console):**
```
Uncaught ReferenceError: jQuery is not defined
```

**Plain English:** JavaScript code attempted to use jQuery but jQuery is not loaded on the page.

**Most Likely Causes:**
1. A plugin or theme deregistered jQuery (`wp_deregister_script('jquery')`).
2. jQuery was moved to the footer but inline scripts in the `<head>` depend on it.
3. A CDN-managed jQuery failed to load.
4. The theme loads a custom jQuery version that conflicts with WP's version.

**Severity:** High (breaks all jQuery-dependent UI)

**Immediate Action:** Check browser Network tab to confirm jQuery file loaded (status 200). Search all active plugin and theme files for `wp_deregister_script('jquery')`. See Checklist Checkpoint 13.

**Permanent Fix Category:** Remove the deregister call / Correct script load order / Fix CDN fallback.

**Component:** Plugin / Theme

---

### Pattern 4.2

**Error String (REST API response):**
```
{"code":"rest_forbidden","message":"Sorry, you are not allowed to do that.","data":{"status":403}}
```

**Plain English:** The REST API request was blocked due to insufficient permissions or an authentication failure.

**Most Likely Causes:**
1. A security plugin (Wordfence, iThemes Security) is blocking REST API access for non-logged-in users.
2. The request is missing authentication credentials.
3. A plugin is using `add_filter('rest_authentication_errors', ...)` to block access.
4. The user making the request does not have the capability required by the endpoint.

**Severity:** High

**Immediate Action:** Test the REST API without security plugins active (Checkpoint 5). Check if the endpoint requires authentication and whether the request includes proper nonces or OAuth credentials.

**Permanent Fix Category:** Security plugin configuration (whitelist the endpoint) / Authentication fix.

**Component:** Plugin (security) / WordPress core

---

### Pattern 4.3

**Error String (REST API response):**
```
{"code":"rest_no_route","message":"No route was found matching the URL and request method.","data":{"status":404}}
```

**Plain English:** The REST API URL is correct and reachable, but the specific endpoint requested doesn't exist.

**Most Likely Causes:**
1. The plugin that registers the custom REST endpoint is deactivated.
2. The endpoint was removed in a plugin update.
3. The REST API namespace or path changed.
4. Rewrite rules are stale (endpoint registered but rules not flushed).

**Severity:** High

**Immediate Action:** Go to Settings > Permalinks > Save Changes to flush rewrite rules. Verify the plugin that registers the endpoint is active.

**Permanent Fix Category:** Rewrite flush / Plugin activation / API path correction.

**Component:** Plugin / WordPress core

---

### Pattern 4.4

**Error String (browser console or network response):**
```
-1
```
(response body is literally `-1` from `admin-ajax.php`)

**Plain English:** An AJAX request was sent to `admin-ajax.php` but the `wp_ajax_` or `wp_ajax_nopriv_` action was not registered. WordPress returns `-1` for unrecognized or unauthorized actions.

**Most Likely Causes:**
1. The plugin that handles the AJAX action is deactivated.
2. The user is not logged in but the action only accepts logged-in users (`wp_ajax_` without `wp_ajax_nopriv_`).
3. A nonce verification failed and the plugin returns `-1` as its error response.
4. The action hook name in the JavaScript doesn't match the PHP registration.

**Severity:** High

**Immediate Action:** Identify the `action` parameter in the AJAX request (visible in the Network tab payload). Search the plugin code for `wp_ajax_<action_name>`. Check nonce handling.

**Permanent Fix Category:** Plugin activation / Code fix (add `wp_ajax_nopriv_` hook for public AJAX) / Nonce fix.

**Component:** Plugin

---

### Pattern 4.5

**Error String (browser console):**
```
Uncaught TypeError: fn.apply is not a function
```
or
```
TypeError: $.fn.pluginName is not a function
```

**Plain English:** A jQuery plugin method was called but the jQuery plugin/extension that defines it is not loaded, or a different (incompatible) version of jQuery is in use.

**Most Likely Causes:**
1. Two plugins loading different jQuery versions — one plugin's jQuery replaced the registered version.
2. A jQuery plugin (Select2, Chosen, DataTables) is not loaded because a conflict dequeued it.
3. `jQuery.noConflict()` was called improperly, stripping jQuery from `$`.

**Severity:** Medium-High

**Immediate Action:** Check the Network tab for which jQuery version loaded. Check the browser console for the jQuery version: `console.log(jQuery.fn.jquery)`. Identify which plugin loads its own jQuery.

**Permanent Fix Category:** Plugin conflict resolution / Correct jQuery handling (use `(function($){ ... })(jQuery)` pattern).

**Component:** Plugin / Theme

---

## Section 5: File and Permission Errors

---

### Pattern 5.1

**Error String:**
```
PHP Warning: file_put_contents(/path/to/file): failed to open stream: Permission denied in /path/to/plugin/file.php on line N
```

**Plain English:** PHP tried to write to a file but the web server process does not have write permission on that file or directory.

**Most Likely Causes:**
1. Incorrect file/directory permissions.
2. File owned by a different system user than the web server process.
3. SELinux or AppArmor blocking write access (`[VPS/DEDI]`).
4. Immutable file flag set.

**Severity:** High (backup, log, and cache-writing features will fail)

**Immediate Action:** Check and fix permissions on the target path. See Checklist Checkpoint 9.

**Permanent Fix Category:** `chmod 755` on directories / `chmod 644` on files / `chown` to web server user.

**Component:** Server configuration / File system

---

### Pattern 5.2

**Error String:**
```
PHP Warning: mkdir(): Permission denied in /path/to/plugin/file.php on line N
```

**Plain English:** A plugin tried to create a directory but lacks write permission on the parent directory.

**Most Likely Causes:**
1. `wp-content/uploads` or a custom directory is not writable.
2. Parent directory owned by root or wrong user.

**Severity:** High

**Immediate Action:** Make the parent directory writable: `chmod 755 /path/to/parent`. Verify web server user owns the directory.

**Permanent Fix Category:** File permission fix. See Checkpoint 9.

**Component:** Server configuration / Plugin

---

### Pattern 5.3

**Error String:**
```
PHP Warning: copy(/path/to/source): failed to open stream: No such file or directory in /path/to/plugin/file.php
```

**Plain English:** A plugin tried to copy a file from a path that doesn't exist.

**Most Likely Causes:**
1. A plugin's asset files were not fully installed.
2. A custom file path configured in the plugin doesn't exist.
3. After a migration, file paths changed.

**Severity:** Medium

**Immediate Action:** Confirm the source file exists. Reinstall the plugin if assets are missing. Update file path settings in the plugin.

**Permanent Fix Category:** Plugin reinstall / Configuration update.

**Component:** Plugin / File system

---

### Pattern 5.4

**Error String:**
```
PHP Warning: unlink(/path/to/file): Permission denied in /path/to/plugin/file.php on line N
```

**Plain English:** A plugin tried to delete a file but lacks permission.

**Most Likely Causes:**
1. File is owned by a different user (e.g., created by root during a manual operation).
2. File has been made immutable (`chattr +i`).

**Severity:** Medium

**Immediate Action:** Change file ownership: `chown www-data:www-data /path/to/file`. Check for immutable flag: `lsattr /path/to/file`.

**Permanent Fix Category:** File ownership correction.

**Component:** Server configuration

---

### Pattern 5.5

**Error String:**
```
PHP Warning: require_once(/path/to/wp-load.php): failed to open stream: No such file or directory
```

**Plain English:** A file is trying to bootstrap WordPress by including `wp-load.php`, but the path is wrong.

**Most Likely Causes:**
1. Site was moved or migrated; absolute paths in plugin code are hardcoded.
2. WordPress is installed in a subdirectory but a plugin assumes the root.
3. A standalone script (wp-cron, custom CLI script) has an incorrect path to WP.

**Severity:** Critical

**Immediate Action:** Identify why the path is wrong. Check `ABSPATH` in `wp-config.php`. For migration issues, verify the WordPress root path.

**Permanent Fix Category:** Path correction / Plugin reconfiguration.

**Component:** Plugin / WordPress core / Migration

---

## Section 6: Duplicator Pro and Backup Plugin Errors

---

### Pattern 6.1

**Error String:**
```
Fatal Error: Maximum execution time of N seconds exceeded
```
*(occurring during Duplicator Pro build, or backup plugin package creation)*

**Plain English:** The backup or package build script exceeded PHP's maximum execution time. The archive was not completed.

**Most Likely Causes:**
1. Site is too large to complete in the host's allowed `max_execution_time` (commonly 30-60 seconds on shared hosts).
2. The backup includes large files that should be excluded (video files, old backups, caches).
3. Database export is slow due to large tables.

**Severity:** High (backup fails to complete)

**Immediate Action:**
1. Check Duplicator Pro's scan results for large files/tables before building.
2. Add exclusions for `wp-content/cache/`, `wp-content/uploads/backups/`, large media directories.
3. Enable Duplicator Pro's "DupArchive" format or chunked processing if available.
4. Ask host to increase `max_execution_time` or use WP-CLI: `wp duplicator:build` (bypasses PHP time limit).

**Permanent Fix Category:** Configuration (exclusions + archive format) / Hosting plan upgrade.

**Component:** Backup plugin / Server configuration

---

### Pattern 6.2

**Error String (Duplicator Pro / backup plugin log):**
```
ERROR: Storage quota exceeded. Unable to write archive to remote storage.
```
or:
```
ERROR: Unable to connect to storage provider. Response: 403 Forbidden
```

**Plain English:** The backup could not be saved to the remote storage destination (S3, Google Drive, Dropbox, FTP) because the storage is full, credentials are invalid, or access was revoked.

**Most Likely Causes:**
1. Remote storage is at capacity.
2. Storage credentials (API key, token, FTP password) have expired or been rotated.
3. The storage provider revoked access (e.g., Google Drive re-auth required).
4. The storage bucket/folder does not have write permissions.

**Severity:** High (backups are silently failing — data loss risk if unnoticed)

**Immediate Action:** Log into the remote storage console and check available space. Re-authenticate the storage connection in the plugin's settings.

**Permanent Fix Category:** Storage expansion or cleanup / Credential refresh / Storage permission grant.

**Component:** Backup plugin / External storage provider

---

### Pattern 6.3

**Error String (Duplicator Pro installer):**
```
WARN: File lock detected on: /path/to/installer.php. Another process may be running.
```
or:
```
ERROR: Cannot write to wp-config.php - file is locked or read-only
```

**Plain English:** The installer detected a file lock, meaning either another install process is running simultaneously or a previous failed install left a lock file.

**Most Likely Causes:**
1. A previous installation was not completed and left a lock file.
2. Duplicate installer processes launched simultaneously (double-click, browser refresh).
3. `wp-config.php` or the WordPress root directory is read-only.

**Severity:** High

**Immediate Action:** Delete any `.dup_installer_bootlog__*.txt` or `dup-installer-data__*.json` lock files in the installer directory. Ensure no other install process is running. Make `wp-config.php` writable temporarily.

**Permanent Fix Category:** Lock file cleanup / Permission fix.

**Component:** Backup plugin (Duplicator Pro installer)

---

### Pattern 6.4

**Error String:**
```
ERROR: Backup archive checksum validation failed. Archive may be corrupt.
```
or:
```
ERROR: Archive extraction failed. The archive file is incomplete.
```

**Plain English:** The backup archive file is corrupted or was not fully downloaded/transferred.

**Most Likely Causes:**
1. Download was interrupted (browser closed, network dropped).
2. FTP transfer used ASCII mode instead of binary mode, corrupting the file.
3. The build was interrupted by a timeout (Pattern 6.1) before the archive was finalized.
4. PHP post-processing (output buffering, compression) corrupted the download stream.

**Severity:** Critical (unusable backup)

**Immediate Action:** Re-download the archive. Verify the checksum (Duplicator provides an `.sha256` hash file). Use binary mode for FTP transfers. If the archive is consistently corrupt, check for PHP output handlers.

**Permanent Fix Category:** Re-generate the backup. Fix the underlying build issue (timeout, output buffering).

**Component:** Backup plugin / Server / File transfer

---

### Pattern 6.5

**Error String:**
```
NOTICE: Could not find database credentials in wp-config.php
```
or (Duplicator installer):
```
ERROR: Database test failed. Unable to connect to database with provided credentials.
```

**Plain English:** During a migration or restore, the installer cannot connect to the target database using the provided credentials.

**Most Likely Causes:**
1. Wrong database name, username, or password entered in the installer.
2. The database user has not been granted privileges on the database.
3. The database host is not `localhost` — remote DB host or socket path needed.
4. MySQL is not running on the target server.

**Severity:** Critical (migration cannot proceed)

**Immediate Action:** Verify DB credentials in cPanel/phpMyAdmin. Run `mysql -u user -p dbname` to test credentials. Ensure the DB user has `ALL PRIVILEGES` on the database.

**Permanent Fix Category:** Credential correction / Privilege grant.

**Component:** Backup plugin / Database / Server

---

### Pattern 6.6

**Error String:**
```
WARNING: wp-content/uploads directory is not writable
```
or (backup/restore plugin):
```
ERROR: Cannot write temporary files to /path/to/wp-content/. Ensure the directory is writable.
```

**Plain English:** A backup or migration plugin needs to write temporary files or extract archives into `wp-content` or `uploads`, but the directory is not writable.

**Most Likely Causes:**
1. Incorrect file permissions on `wp-content/` or `wp-content/uploads/`.
2. Disk quota reached (no space left on device).

**Severity:** High

**Immediate Action:** Fix directory permissions: `chmod 755 wp-content/uploads`. Check disk space: `df -h`. See Checkpoint 9.

**Permanent Fix Category:** Permission fix / Disk space expansion.

**Component:** Backup plugin / Server

---

## Section 7: HTTP Errors on Specific WordPress Pages

---

### Pattern 7.1

**Error:** HTTP 500 Internal Server Error on all pages

**Plain English:** The server encountered an unhandled error and could not serve the page.

**Most Likely Causes:**
1. PHP fatal error (see Section 1 patterns).
2. `.htaccess` file syntax error.
3. PHP memory exhaustion (Pattern 1.1).
4. Server-level error (Apache/Nginx misconfiguration).

**Severity:** Critical

**Immediate Action:**
1. Check `debug.log` for a PHP fatal (Section 1).
2. Rename `.htaccess` to `.htaccess.bak` — if the 500 clears, the `.htaccess` is corrupt.
3. Check the server's Apache/Nginx error log: `/var/log/apache2/error.log` or `/var/log/nginx/error.log`.

**Permanent Fix Category:** As per specific error found.

**Component:** WordPress core / Plugin / Server

---

### Pattern 7.2

**Error:** HTTP 500 only on `/wp-admin/`

**Plain English:** A fatal error occurs specifically in the admin area. The frontend may work.

**Most Likely Causes:**
1. An admin-only plugin or script has a fatal error.
2. An admin-area hook or page callback is failing.
3. Memory exhaustion only triggered by admin page load.

**Severity:** High

**Immediate Action:** Check debug.log for fatals. Deactivate plugins via FTP (rename plugin folders). See Checkpoint 5.

**Permanent Fix Category:** Plugin conflict resolution / Code fix.

**Component:** Plugin

---

### Pattern 7.3

**Error:** HTTP 503 Service Unavailable

**Plain English:** The server is temporarily unable to handle the request.

**Most Likely Causes:**
1. WordPress maintenance mode active (`.maintenance` file in WP root).
2. Server is overloaded (too many connections, high load average).
3. PHP-FPM pool exhausted (too many concurrent PHP processes).
4. MySQL unavailable (see Pattern 3.6).

**Severity:** Critical

**Immediate Action:**
1. Check for `.maintenance` file in WP root — delete it if present.
2. Check server load: `top` or `htop`.
3. Check PHP-FPM status.

**Permanent Fix Category:** Maintenance mode fix / Server capacity planning.

**Component:** WordPress core / Server

---

### Pattern 7.4

**Error:** HTTP 403 Forbidden on `/wp-admin/` or `/wp-admin/admin-ajax.php`

**Plain English:** Access to the admin area or AJAX endpoint is being denied by the server or a security plugin.

**Most Likely Causes:**
1. A security plugin (Wordfence, iThemes Security) is blocking the IP.
2. `.htaccess` contains an IP-based block rule.
3. Cloudflare or another WAF is blocking the request.
4. The hosting provider's firewall is blocking the admin URL pattern.

**Severity:** High

**Immediate Action:**
1. Check `.htaccess` for `Deny from` rules or `<Files wp-login.php>` blocks.
2. Check the security plugin's blocked IP list.
3. Whitelist the IP in Cloudflare or WAF if applicable.

**Permanent Fix Category:** Security plugin configuration / Firewall rule correction.

**Component:** Security plugin / Server / CDN/WAF

---

### Pattern 7.5

**Error:** HTTP 404 on all posts/pages (but not the homepage)

**Plain English:** WordPress cannot route requests for individual posts/pages. The rewrite rules are not working.

**Most Likely Causes:**
1. `mod_rewrite` is disabled or `.htaccess` is missing/corrupt (Checkpoint 11).
2. Permalink structure is set to "Plain."
3. `AllowOverride All` not set in Apache config.

**Severity:** High

**Immediate Action:** Go to Settings > Permalinks > Save Changes. See Checkpoint 11.

**Permanent Fix Category:** Server configuration fix / `.htaccess` regeneration.

**Component:** Server configuration / WordPress core

---

### Pattern 7.6

**Error:** HTTP 403 Forbidden specifically on media files in `/wp-content/uploads/`

**Plain English:** Direct access to uploaded files is being blocked.

**Most Likely Causes:**
1. An `.htaccess` file inside `wp-content/uploads/` is denying direct file access.
2. A security plugin added file protection rules.
3. The uploads directory has incorrect permissions (not readable by the web server).

**Severity:** Medium

**Immediate Action:** Check for an `.htaccess` file inside `wp-content/uploads/`. Delete or correct it. Verify directory permissions are 755.

**Permanent Fix Category:** `.htaccess` correction / Permission fix.

**Component:** Server configuration / Security plugin

---

## Section 8: Additional High-Value Patterns

---

### Pattern 8.1

**Error String:**
```
PHP Deprecated: Function WP_User_Query::prepare_query is deprecated since version X.X.X! Use WP_User_Query::prepare() instead.
```

**Plain English:** A plugin is calling a deprecated WordPress function. It still works but will break in a future WP version.

**Most Likely Causes:**
1. Plugin has not been updated to use the replacement function.
2. Plugin is years out of date.

**Severity:** Low (now) — Medium (future)

**Immediate Action:** No immediate action needed. Flag to the user that this plugin needs an update for future WordPress compatibility.

**Permanent Fix Category:** Plugin update / Code fix.

**Component:** Plugin

---

### Pattern 8.2

**Error String:**
```
PHP Warning: A non-numeric value encountered in /path/to/plugin/file.php on line N
```

**Plain English:** PHP 7.1+ throws this warning when a non-numeric value (string, null) is used in a mathematical operation.

**Most Likely Causes:**
1. A database value expected to be numeric is empty or contains text.
2. A plugin option defaults to an empty string instead of `0`.
3. PHP 7.1+ strict behavior triggered by code that was previously silently accepted.

**Severity:** Low-Medium

**Immediate Action:** Check the plugin option values for the field on the indicated line. Reset plugin settings to defaults if corrupted.

**Permanent Fix Category:** Code fix (type casting: `(int)`, `(float)` before arithmetic).

**Component:** Plugin

---

### Pattern 8.3

**Error String (browser console):**
```
Access to XMLHttpRequest at 'https://example.com/wp-json/...' from origin 'https://other-domain.com' has been blocked by CORS policy: No 'Access-Control-Allow-Origin' header is present
```

**Plain English:** A REST API request was made from a different domain (or subdomain) and the server does not allow cross-origin requests.

**Most Likely Causes:**
1. A decoupled/headless WordPress frontend on a different domain making REST API calls.
2. A plugin or app on a subdomain calling the REST API on the main domain.
3. Missing CORS headers in WordPress or the web server config.

**Severity:** High (API calls fail entirely for cross-origin consumers)

**Immediate Action:** Add CORS headers via a plugin (e.g., "WP CORS") or directly in the theme's `functions.php`:
```php
add_action('rest_api_init', function() {
    remove_filter('rest_pre_serve_request', 'rest_send_cors_headers');
    add_filter('rest_pre_serve_request', function($served) {
        header('Access-Control-Allow-Origin: https://other-domain.com');
        header('Access-Control-Allow-Methods: GET, POST, OPTIONS');
        header('Access-Control-Allow-Credentials: true');
        return $served;
    });
}, 15);
```

**Permanent Fix Category:** CORS configuration (server or WordPress level).

**Component:** WordPress core / Server configuration

---

### Pattern 8.4

**Error String (Cron / Background Process):**
```
PHP Fatal error: Uncaught Exception: Cron lock timeout in /path/to/wp-includes/class-wp-hook.php
```
or debug.log shows cron events not firing at expected intervals.

**Plain English:** WordPress cron is not running reliably. Scheduled tasks (backups, cleanup, emails) are missed.

**Most Likely Causes:**
1. `DISABLE_WP_CRON` is set to `true` in `wp-config.php` without a real cron job configured.
2. Site receives very low traffic so WP-Cron (which piggybacks on page visits) rarely triggers.
3. A cron event is crashing and blocking the queue.

**Severity:** Medium (background operations fail silently)

**Immediate Action:**
```bash
wp cron event list        # Show pending cron events
wp cron event run --due-now  # Manually run due events
```
Check `wp-config.php` for `DISABLE_WP_CRON`.

**Permanent Fix Category:** Set up a real system cron job:
```
*/5 * * * * curl https://example.com/wp-cron.php?doing_wp_cron >/dev/null 2>&1
```
Or: `*/5 * * * * wp cron event run --due-now --path=/path/to/wordpress`

**Component:** WordPress core / Server configuration

---

### Pattern 8.5

**Error String:**
```
PHP Warning: Invalid argument supplied for foreach() in /path/to/plugin/file.php on line N
```
*(PHP 7.x)*
or (PHP 8.x):
```
PHP Warning: foreach() argument must be of type array|object, null given
```

**Plain English:** A `foreach` loop was given a null or non-array value. This usually means a function returned null or false when the plugin expected an array.

**Most Likely Causes:**
1. A database query returned no results (null/false) instead of an empty array.
2. An API response was null (API request failed).
3. A plugin option value is missing or corrupt.

**Severity:** Medium

**Immediate Action:** Identify the file and line. Check the data source (DB query or API call) just before the `foreach`. Reset plugin settings if option values are corrupt.

**Permanent Fix Category:** Code fix (`if (is_array($data))` guard before `foreach`) / Data integrity fix.

**Component:** Plugin

---

### Pattern 8.6

**Error String:**
```
PHP Notice: Trying to access array offset on value of type null in /path/to/file.php on line N
```
*(PHP 7.4+)*

**Plain English:** Code tried to access an array index (e.g., `$data['key']`) on a variable that is null.

**Most Likely Causes:**
1. A function returned null instead of an array.
2. A database row or API response was empty.
3. Code written before PHP 7.4 (which introduced this notice) hasn't been updated.

**Severity:** Low

**Immediate Action:** Usually safe to acknowledge and monitor. If the notice accompanies broken functionality, trace the null value back to its source.

**Permanent Fix Category:** Code fix (null check before array access).

**Component:** Plugin / Theme

---

### Pattern 8.7

**Error String (wp-login.php or admin):**
```
ERROR: Cookies are blocked or not supported by your browser. You must enable cookies to use WordPress.
```

**Plain English:** WordPress cannot set the authentication cookie. The user cannot log in.

**Most Likely Causes:**
1. Browser cookies are disabled.
2. The `siteurl` in the database does not match the URL used to access the login page (common after migration).
3. HTTPS/HTTP mismatch — cookie is set as `Secure` but access is over HTTP.
4. A caching plugin is caching the login page.

**Severity:** High

**Immediate Action:**
1. Check `wp option get siteurl` and `wp option get home` — they must match the URL being used.
2. Ensure the login page is served over HTTPS if `COOKIE_DOMAIN` or `COOKIEPATH` rely on it.
3. Exclude `wp-login.php` from all caching.

**Permanent Fix Category:** URL configuration fix / Cache exclusion.

**Component:** WordPress core / Caching plugin / Configuration

---

*End of WordPress Error Pattern Library*
*Cross-reference: wp-troubleshooting-checklist.md for the full diagnostic workflow*
