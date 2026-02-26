# WordPress Log Formats Reference

This document is loaded by the `ts-log-analyzer` sub-agent before parsing any logs. It defines the exact structure, syntax, and extraction methods for every log format encountered in WordPress environments.

---

## 1. WordPress debug.log

### Location
`wp-content/debug.log`

Logging is controlled by constants in `wp-config.php`:

```php
define( 'WP_DEBUG', true );
define( 'WP_DEBUG_LOG', true );   // writes to wp-content/debug.log
define( 'WP_DEBUG_DISPLAY', false ); // hides errors from screen in production
```

`WP_DEBUG_LOG` can also be set to a custom path string instead of `true`, e.g.:
```php
define( 'WP_DEBUG_LOG', '/home/user/logs/wp-debug.log' );
```

### Entry Format

Each entry is a single line (or multi-line for stack traces) with this general structure:

```
[DD-Mon-YYYY HH:MM:SS UTC] PHP {Type}: {Message} in {/absolute/path/to/file.php} on line {N}
```

### Timestamp Format

```
[26-Feb-2026 14:32:07 UTC]
```

- Day is zero-padded
- Month is three-letter abbreviation (Jan, Feb, Mar, Apr, May, Jun, Jul, Aug, Sep, Oct, Nov, Dec)
- Year is four digits
- Time is 24-hour HH:MM:SS
- Timezone is always UTC in the log regardless of WordPress timezone setting

### Entry Types and Examples

**PHP Notice**
```
[26-Feb-2026 14:32:07 UTC] PHP Notice:  Undefined index: billing_phone in /var/www/html/wp-content/plugins/woocommerce/includes/class-wc-checkout.php on line 842
```

**PHP Warning**
```
[26-Feb-2026 14:33:15 UTC] PHP Warning:  array_merge(): Expected parameter 2 to be an array, null given in /var/www/html/wp-content/themes/storefront-child/functions.php on line 57
```

**PHP Deprecated**
```
[26-Feb-2026 14:34:01 UTC] PHP Deprecated:  wp_make_content_images_responsive is deprecated since version 5.5.0! Use wp_filter_content_tags() instead. in /var/www/html/wp-includes/functions.php on line 5765
```

**PHP Fatal Error**
```
[26-Feb-2026 14:35:44 UTC] PHP Fatal error:  Uncaught Error: Call to undefined function get_woocommerce_currency() in /var/www/html/wp-content/plugins/woocommerce-subscriptions/includes/class-wcs-cart-renewal.php:312
Stack trace:
#0 /var/www/html/wp-content/plugins/woocommerce-subscriptions/includes/class-wcs-cart-renewal.php(245): WCS_Cart_Renewal->setup_cart()
#1 /var/www/html/wp-includes/class-wp-hook.php(308): WCS_Cart_Renewal->maybe_setup_cart()
#2 /var/www/html/wp-includes/class-wp-hook.php(332): WP_Hook->apply_filters()
#3 /var/www/html/wp-includes/plugin.php(517): WP_Hook->do_action()
#4 /var/www/html/wp-includes/functions.php(1442): do_action()
#5 {main}
  thrown in /var/www/html/wp-content/plugins/woocommerce-subscriptions/includes/class-wcs-cart-renewal.php on line 312
```

**PHP Parse Error** (syntax error, always fatal)
```
[26-Feb-2026 14:36:10 UTC] PHP Parse error:  syntax error, unexpected '}' in /var/www/html/wp-content/themes/divi-child/functions.php on line 23
```

**PHP Fatal error: Maximum execution time**
```
[26-Feb-2026 14:37:22 UTC] PHP Fatal error:  Maximum execution time of 30 seconds exceeded in /var/www/html/wp-content/plugins/woocommerce/includes/class-wc-product-variable.php on line 588
```

**PHP Fatal error: Memory exhausted**
```
[26-Feb-2026 14:38:05 UTC] PHP Fatal error:  Allowed memory size of 134217728 bytes exhausted (tried to allocate 20480 bytes) in /var/www/html/wp-content/plugins/elementor/core/files/manager.php on line 217
```

**WP_Error object logged via error_log()**
```
[26-Feb-2026 14:39:00 UTC] PHP Notice:  WP_Error Object
(
    [errors] => Array
        (
            [rest_forbidden] => Array
                (
                    [0] => Sorry, you are not allowed to do that.
                )
        )

    [error_data] => Array
        (
            [rest_forbidden] => 401
        )
)
 in /var/www/html/wp-content/plugins/my-plugin/api/class-rest-controller.php on line 88
```

### Stack Trace Structure

Stack traces appear immediately after a Fatal error line. Each frame is:
```
#{frame_number} {/absolute/path/to/file.php}({line}): {Class}->{method}({args})
```

- Frame `#0` is the immediate call site of the error
- The highest frame number is the outermost caller (usually `{main}`)
- The final line restates where the exception was thrown

### Extracting Relevant Lines

When parsing debug.log, apply this priority order:

1. **Fatal errors first** — search for `PHP Fatal error:` and `PHP Parse error:`. These are always the primary issue.
2. **Errors before the fatal** — check the 10-20 lines before a Fatal for Notices or Warnings that may have triggered it.
3. **Repeated entries** — identical lines repeated hundreds of times indicate a loop; note the count and treat as one issue.
4. **Plugin/theme path identification** — extract the file path from each error. Paths containing `wp-content/plugins/{slug}` or `wp-content/themes/{slug}` identify the responsible component.
5. **Core file errors** — errors in `wp-includes/` or `wp-admin/` files are almost always triggered by a plugin or theme call, not a core bug. Look at the frame above in the stack trace.

---

## 2. WooCommerce Logs

### File Location and Naming Convention

```
wp-content/uploads/wc-logs/{source}-{YYYY-MM-DD}-{hash}.log
```

- `{source}` is the logging source identifier (e.g., `woocommerce`, `payment-gateways`, `fatal-errors`, `stripe`, `wc-api`)
- `{YYYY-MM-DD}` is the date the file was created
- `{hash}` is a random 8-character hex string for uniqueness (e.g., `a1b2c3d4`)

**Examples:**
```
wp-content/uploads/wc-logs/woocommerce-2026-02-26-3f8a1d92.log
wp-content/uploads/wc-logs/stripe-2026-02-26-c4e7b201.log
wp-content/uploads/wc-logs/fatal-errors-2026-02-26-88fa3310.log
wp-content/uploads/wc-logs/wc-api-2026-02-26-12cd9a44.log
wp-content/uploads/wc-logs/wc-webhooks-2026-02-26-5b8f2e67.log
```

Logs can also be viewed in WP Admin under **WooCommerce > Status > Logs**.

### Severity Levels (PSR-3 Standard, Low to High)

| Level | Integer | Meaning |
|-------|---------|---------|
| debug | 100 | Verbose tracing, request/response dumps |
| info | 200 | Normal operational events (order created, payment processed) |
| notice | 250 | Significant but expected events |
| warning | 300 | Unexpected but recoverable issues |
| error | 400 | Runtime errors that do not halt execution |
| critical | 500 | Critical conditions, component unavailable |
| alert | 550 | Immediate action required |
| emergency | 600 | System unusable |

### Entry Structure

```
{YYYY-MM-DD}T{HH:MM:SS}+00:00 {LEVEL} {SOURCE} {MESSAGE} {"context_key":"context_value",...}
```

**Field breakdown:**
- Timestamp: ISO 8601 format, always UTC (`+00:00`)
- Level: uppercase (DEBUG, INFO, NOTICE, WARNING, ERROR, CRITICAL, ALERT, EMERGENCY)
- Source: matches the log file source slug
- Message: human-readable description
- Context: JSON object appended after the message (may be empty `{}` or absent)

### Example Entries

**Order created (info)**
```
2026-02-26T14:32:07+00:00 INFO woocommerce Order #4521 created. {"order_id":4521,"status":"pending","total":"129.00","currency":"USD"}
```

**Payment gateway debug (debug)**
```
2026-02-26T14:32:08+00:00 DEBUG stripe Stripe Request: charge.create {"amount":12900,"currency":"usd","source":"tok_visa","description":"Order 4521"}
```

**Payment gateway response (debug)**
```
2026-02-26T14:32:09+00:00 DEBUG stripe Stripe Response: {"id":"ch_3OqX2eLkdIwHu7ix0fK9YRNA","object":"charge","amount":12900,"captured":true,"status":"succeeded"}
```

**Payment failure (error)**
```
2026-02-26T14:45:13+00:00 ERROR stripe Stripe card error: Your card was declined. {"order_id":4522,"code":"card_declined","decline_code":"insufficient_funds","charge_id":"ch_3OqX3eLkdIwHu7ix1aM8ZSPQ"}
```

**Webhook delivery failure (warning)**
```
2026-02-26T15:01:00+00:00 WARNING wc-webhooks Webhook delivery failed for webhook ID 12 on order 4521. HTTP response: 500. {"webhook_id":12,"event":"order.created","delivery_url":"https://erp.example.com/wc-hook","response_code":500}
```

**Stock update (info)**
```
2026-02-26T15:02:10+00:00 INFO woocommerce Stock for product #881 reduced from 24 to 22. {"product_id":881,"variation_id":0,"old_stock":24,"new_stock":22}
```

**Fatal WooCommerce error (critical)**
```
2026-02-26T15:10:44+00:00 CRITICAL fatal-errors Uncaught exception 'Exception' with message 'Could not connect to WooCommerce. Payment gateway initialization failed.' in /var/www/html/wp-content/plugins/woocommerce-paypal-payments/src/WC/Gateway/PayPalGateway.php:88 {"trace":"#0 /var/www/html/wp-includes/class-wp-hook.php(308): PayPalGateway->init()..."}
```

**Cron job (info)**
```
2026-02-26T16:00:00+00:00 INFO woocommerce Running scheduled action: woocommerce_cleanup_sessions {"memory_used":"34MB","time_elapsed":"0.42s"}
```

### Context JSON Parsing

The context object always follows the message with a single space. Keys vary by event but common ones include:
- `order_id` — WooCommerce order post ID
- `product_id`, `variation_id`
- `user_id`
- `error_code`, `error_message`
- `request`, `response` — raw API payloads (may be nested objects)

---

## 3. Duplicator Pro Log Format

### Log File Locations

| File | Location | Purpose |
|------|----------|---------|
| Main plugin log | `wp-content/backups-dup-pro/logs/duplicator_pro_log.txt` | General plugin events |
| Package build log | `wp-content/backups-dup-pro/tmp/dup-installer-log__[package-hash].txt` | Per-package build log |
| Installer log | Created at restore destination: `dup-installer/logs/installer-log__[hash].txt` | Restore/install log |
| Recovery log | `wp-content/backups-dup-pro/logs/recovery-log.txt` | Recovery point log |

Older versions (pre-4.0) stored logs in `wp-content/backups/` instead.

### Main Plugin Log Entry Format

```
[YYYY-MM-DD HH:MM:SS] [{LEVEL}] {Message}
```

Levels: `INFO`, `WARN`, `ERROR`, `TRACE`, `DEBUG`, `CRITICAL`

**Examples:**
```
[2026-02-26 14:00:01] [INFO] Duplicator Pro 4.5.11 | Package build started | package-name: site-backup-20260226
[2026-02-26 14:00:02] [INFO] Build Mode: Standard | Compression: ZipArchive | Archive: site-backup-20260226_archive.zip
[2026-02-26 14:00:45] [INFO] Scanner complete | Files: 48,221 | DB Tables: 87 | Archive size: 1.4 GB
[2026-02-26 14:01:12] [WARN] File read timeout on: /var/www/html/wp-content/uploads/2024/08/large-video.mp4 | Skipped
[2026-02-26 14:03:55] [ERROR] ZipArchive::addFile() failed on: /var/www/html/wp-content/cache/autoptimize/js/autoptimize_abc123.js | Permission denied
[2026-02-26 14:04:10] [INFO] Archive complete | Checksum: md5:a1b2c3d4e5f6789012345678 | Time: 248s
[2026-02-26 14:04:11] [INFO] Database export complete | Size: 18.2 MB | Tables: 87
[2026-02-26 14:04:12] [INFO] Package build complete | Status: Good | Package: site-backup-20260226
```

### Package Build Log Structure

The per-package log is verbose and structured in phases:

```
==================================
Duplicator Pro | Package: site-backup-20260226
Build Date: 2026-02-26 14:00:01
Version: 4.5.11
==================================

--- PHASE 1: SCAN ---
[2026-02-26 14:00:02] [INFO] Scanning file system...
[2026-02-26 14:00:44] [INFO] Scan complete: 48221 files, 1823 dirs

--- PHASE 2: BUILD ---
[2026-02-26 14:00:45] [INFO] Building archive...
[2026-02-26 14:03:54] [INFO] Archive built: site-backup-20260226_archive.zip

--- PHASE 3: DATABASE ---
[2026-02-26 14:03:55] [INFO] Exporting database...
[2026-02-26 14:04:10] [INFO] Database export complete

--- PHASE 4: FINALIZE ---
[2026-02-26 14:04:11] [INFO] Writing installer...
[2026-02-26 14:04:12] [INFO] Package finalized: PASS

RESULT: SUCCESS
Warnings: 1
Errors: 0
```

### Key Events to Look For

| Log Pattern | Meaning |
|-------------|---------|
| `ZipArchive::addFile() failed` | File permission issue or locked file |
| `Maximum execution time` | Server timeout during build — increase `max_execution_time` |
| `Allowed memory size` | Memory limit too low — increase `memory_limit` |
| `MySQL Error` or `DB Export failed` | Database connection or permission issue |
| `RESULT: FAILED` | Package build did not complete — check errors above it |
| `checksum mismatch` | Archive corruption — do not use this package |
| `File read timeout` | Large file skipped — verify backup completeness |
| `Safe Mode: ON` | Plugin running in safe mode due to previous failure |

---

## 4. Generic WordPress Plugin Log Patterns

When a user shares logs from an unfamiliar plugin, use these patterns to locate and parse the log format.

### Identifying a Plugin's Logging Implementation

**Pattern 1: PHP native `error_log()`**

Search the plugin codebase for:
```
grep -r "error_log(" wp-content/plugins/{plugin-slug}/
```

Entries appear in PHP's error log (usually `debug.log` or server error log), prefixed with the PHP error type. Example in code:
```php
error_log( 'MyPlugin: Order sync failed for order ' . $order_id );
```
Produces in debug.log:
```
[26-Feb-2026 14:32:07 UTC] PHP Notice:  MyPlugin: Order sync failed for order 4521 in /var/www/html/wp-content/plugins/my-plugin/sync.php on line 44
```

**Pattern 2: WooCommerce Logger (`WC_Logger`)**

Plugins using WooCommerce's logger write to the WC log directory:
```php
$logger = wc_get_logger();
$logger->info( 'Processing order', array( 'source' => 'my-plugin', 'order_id' => $order_id ) );
```
File created: `wp-content/uploads/wc-logs/my-plugin-{date}-{hash}.log`

**Pattern 3: Custom Logger Class**

Search for:
```
grep -r "class.*[Ll]og" wp-content/plugins/{plugin-slug}/includes/
grep -r "function log\|function write_log\|function add_log" wp-content/plugins/{plugin-slug}/
```

Look for `log_file` or `log_path` properties to find where it writes. Common paths:
- `wp-content/plugins/{slug}/logs/`
- `wp-content/uploads/{slug}/logs/`
- `wp-content/uploads/wc-logs/` (if WC-dependent)

**Pattern 4: `WP_Error` Objects**

Not written to files by default. They are returned from functions and must be inspected in code. If a support user shares a `WP_Error` dump:
```php
WP_Error Object
(
    [errors] => Array
        (
            [http_request_failed] => Array
                (
                    [0] => cURL error 28: Operation timed out after 5000 milliseconds
                )
        )
    [error_data] => Array ()
)
```
The error code is `http_request_failed` and the message is the cURL timeout description.

**Pattern 5: Monolog-based Logging**

Some modern plugins use Monolog. Entries look like:
```
[2026-02-26 14:32:07] plugin.ERROR: Failed to authenticate with external API {"endpoint":"https://api.example.com/v2/auth","response_code":401} []
```
Format: `[datetime] channel.LEVEL: message {context_json} {extra_json}`

**Pattern 6: Database-stored Logs**

Some plugins log to custom DB tables. Check with:
```sql
SHOW TABLES LIKE '%log%';
SELECT * FROM wp_action_scheduler_logs ORDER BY log_date DESC LIMIT 50;
SELECT * FROM wp_wc_admin_notes ORDER BY date_created DESC LIMIT 20;
```

---

## 5. Server and Hosting Logs

### Apache Error Log

**Format:**
```
[Day Mon DD HH:MM:SS.microseconds YYYY] [module:level] [pid NNNN] file.c(line): [client IP:port] message, referer: URL
```

**Examples:**
```
[Thu Feb 26 14:32:07.123456 2026] [php:error] [pid 12345] [client 203.0.113.45:52341] PHP Fatal error:  Allowed memory size of 134217728 bytes exhausted in /var/www/html/wp-content/plugins/elementor/core/files/manager.php on line 217, referer: https://example.com/wp-admin/
[Thu Feb 26 14:33:00.654321 2026] [core:error] [pid 12346] [client 203.0.113.45:52350] AH00124: Request exceeded the limit of 10 internal redirects due to probable configuration error.
[Thu Feb 26 14:34:10.001234 2026] [authz_core:error] [pid 12347] [client 203.0.113.45:52361] AH01630: client denied by server configuration: /var/www/html/wp-content/uploads/2026/02/shell.php
```

**Location on common hosts:**
- cPanel: `/home/{username}/logs/error_log` or `/usr/local/apache/logs/error_log`
- Ubuntu/Debian: `/var/log/apache2/error.log`
- CentOS/RHEL: `/var/log/httpd/error_log`

### Nginx Error Log

**Format:**
```
YYYY/MM/DD HH:MM:SS [level] PID#TID: *connection_id message, client: IP, server: domain, request: "METHOD /path HTTP/version", host: "domain", referrer: "URL"
```

**Examples:**
```
2026/02/26 14:32:07 [error] 12345#12345: *88 FastCGI sent in stderr: "PHP message: PHP Fatal error: Uncaught Error: Call to undefined function wc_get_order() in /var/www/html/wp-content/plugins/my-plugin/class-sync.php:55" while reading response header from upstream, client: 203.0.113.45, server: example.com, request: "POST /wp-admin/admin-ajax.php HTTP/1.1", upstream: "fastcgi://127.0.0.1:9000", host: "example.com"
2026/02/26 14:35:00 [warn] 12345#12345: *89 client intended to send too large body: 12582912 bytes, client: 203.0.113.45, server: example.com, request: "POST /wp-admin/async-upload.php HTTP/1.1"
2026/02/26 14:36:00 [error] 12345#12345: *90 connect() failed (111: Connection refused) while connecting to upstream, client: 203.0.113.45, server: example.com, request: "GET /wp-cron.php HTTP/1.1", upstream: "fastcgi://127.0.0.1:9000"
```

**Location on common hosts:**
- Ubuntu/Debian: `/var/log/nginx/error.log`
- Domain-specific: `/var/log/nginx/{domain}.error.log`
- cPanel (Nginx as proxy): `/home/{username}/logs/{domain}-ssl_error_log`

### PHP-FPM Log

**Format:**
```
[DD-Mon-YYYY HH:MM:SS] WARNING: [pool www] message
[DD-Mon-YYYY HH:MM:SS] ERROR: message
```

**Examples:**
```
[26-Feb-2026 14:32:07] WARNING: [pool www] child 12348 said into stderr: "NOTICE: PHP message: PHP Fatal error: Allowed memory size exhausted in /var/www/html/wp-content/plugins/elementor/core/files/manager.php on line 217"
[26-Feb-2026 14:40:00] WARNING: [pool www] server reached max_children (50), consider raising it
[26-Feb-2026 14:41:00] ERROR: [pool www] server reached pm.max_children setting (50), consider raising it
```

**Location:**
- Ubuntu/Debian: `/var/log/php8.x-fpm.log` or `/var/log/php-fpm/error.log`
- cPanel: `/opt/cpanel/ea-php{ver}/root/usr/var/log/php-fpm/error.log`

### Log Locations by Hosting Provider

| Host | PHP Error Log | Server Error Log | Access Log |
|------|------------|-----------------|------------|
| cPanel (Apache) | `/home/{user}/logs/error_log` | Same | `/home/{user}/logs/{domain}-access_log` |
| cPanel (LiteSpeed) | `/home/{user}/logs/{domain}.error_log` | Same | `/home/{user}/logs/{domain}.access_log` |
| WP Engine | `/tmp/php-errors` (via SFTP) | Not accessible | Via dashboard only |
| Kinsta | Via MyKinsta dashboard > Logs (PHP errors & Nginx) | Via dashboard | Via dashboard |
| Cloudways | `/home/master/applications/{app}/logs/apache2/error.log` | Same | Same |
| SiteGround | `/home/{user}/logs/{domain}/error_log` | Same | Same |
| Flywheel/Local | `/app/logs/php-errors.log` | N/A (Local) | N/A |
| Pressable | Via dashboard SSH tab, `/tmp/php-errors.log` | Not accessible | Via dashboard |
| Digital Ocean (LAMP) | `/var/log/apache2/error.log` | Same | `/var/log/apache2/access.log` |

---

## 6. Log Extraction Commands

These are the exact commands support members should use. Always run these via SSH or the host's terminal. All commands produce manageable output suitable for pasting into a ticket.

### debug.log — Last 100 Lines
```bash
tail -n 100 /var/www/html/wp-content/debug.log
```

### debug.log — Last 100 Fatal Errors Only
```bash
grep -n "PHP Fatal error\|PHP Parse error" /var/www/html/wp-content/debug.log | tail -n 20
```

### debug.log — All Errors From a Specific Plugin
```bash
grep -n "plugins/woocommerce-subscriptions" /var/www/html/wp-content/debug.log | tail -n 50
```

### debug.log — Entries From the Last Hour
```bash
awk -v d="$(date -u +'%d-%b-%Y %H' --date='1 hour ago')" '$0 ~ d' /var/www/html/wp-content/debug.log
```

### debug.log — Count Unique Errors (Deduplicate Repeated Notices)
```bash
grep "PHP " /var/www/html/wp-content/debug.log | sed 's/\[.*\] //' | sort | uniq -c | sort -rn | head -20
```

### WooCommerce Logs — Latest Log for a Source
```bash
ls -lt /var/www/html/wp-content/uploads/wc-logs/ | grep "woocommerce-" | head -1
tail -n 100 /var/www/html/wp-content/uploads/wc-logs/woocommerce-$(date +%Y-%m-%d)-*.log 2>/dev/null || ls /var/www/html/wp-content/uploads/wc-logs/woocommerce-*.log | tail -1 | xargs tail -n 100
```

### WooCommerce Logs — Errors and Criticals Only
```bash
grep -h " ERROR \| CRITICAL \| ALERT \| EMERGENCY " /var/www/html/wp-content/uploads/wc-logs/*.log | tail -n 50
```

### WooCommerce Logs — All Stripe Log Errors
```bash
grep " ERROR \| CRITICAL " /var/www/html/wp-content/uploads/wc-logs/stripe-*.log | tail -n 30
```

### Apache Error Log — Last 50 PHP Errors
```bash
grep "PHP" /home/$(whoami)/logs/error_log | tail -n 50
```

### Apache Error Log — Errors From the Last 10 Minutes
```bash
awk -v d="$(date +'%d/%b/%Y:%H:%M' --date='10 minutes ago')" '$0 ~ d' /home/$(whoami)/logs/error_log | tail -n 30
```

### Nginx Error Log — Last 50 Lines
```bash
tail -n 50 /var/log/nginx/error.log
```

### Nginx Error Log — FastCGI/PHP Errors Only
```bash
grep "FastCGI\|PHP message" /var/log/nginx/error.log | tail -n 30
```

### PHP-FPM Log — Last 50 Lines
```bash
tail -n 50 /var/log/php8.2-fpm.log
```

### Duplicator Pro Log — Last 50 Lines
```bash
tail -n 50 /var/www/html/wp-content/backups-dup-pro/logs/duplicator_pro_log.txt
```

### Duplicator Pro — Find Latest Package Log
```bash
ls -lt /var/www/html/wp-content/backups-dup-pro/tmp/dup-installer-log__*.txt 2>/dev/null | head -1 | awk '{print $NF}' | xargs tail -n 80
```

### Count All Log Lines by Hour (Trend Analysis)
```bash
awk '{print $1}' /var/www/html/wp-content/debug.log | grep -oP '\d{2}:\d{2}' | cut -d: -f1 | sort | uniq -c
```

### Check Log File Size Before Reading
```bash
du -sh /var/www/html/wp-content/debug.log /var/www/html/wp-content/uploads/wc-logs/*.log 2>/dev/null
```

### Safe Tail for Large Log Files (Last 200 Lines Without Loading Whole File)
```bash
tail -c 50000 /var/www/html/wp-content/debug.log | strings | tail -n 100
```
