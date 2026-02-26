# WordPress Multisite

**Applies to:** Any WordPress installation with Multisite (WPMU) enabled, regardless of hosting provider. The host environment (shared hosting, WP Engine, Kinsta, VPS, etc.) adds its own layer of considerations — this guide covers the Multisite-specific layer that sits above the host environment.

---

## Environment Overview

WordPress Multisite allows a single WordPress installation to run multiple sites (subsites) from one codebase and one `wp-config.php`. It is enabled by adding `define( 'WP_ALLOW_MULTISITE', true );` to `wp-config.php` and running the network setup. Multisite fundamentally changes the admin structure, the database schema, and how plugins and themes are managed. Troubleshooting on Multisite requires understanding which level of the network a problem exists at.

---

## Multisite Network Structure

### Two Admin Levels

**Network Admin (Super Admin)**
- Accessed at: `yourdomain.com/wp-admin/network/`
- Only Super Admins can access Network Admin.
- Controls network-wide settings: network-activated plugins, available themes, new site registration, user management across the network, and network options stored in `wp_sitemeta`.
- The Super Admin role is separate from and above the site-level Administrator role.

**Subsite Admin (Site Administrator)**
- Accessed at: `yourdomain.com/wp-admin/` (for the root site) or `subsite.domain.com/wp-admin/` or `domain.com/subsite/wp-admin/` depending on network structure.
- Each subsite has its own Administrators who manage only their subsite.
- Subsite Admins cannot activate network-deactivated plugins, cannot access the Network Admin, and cannot change network-level settings.

### Network Types

**Subdomain network** (e.g., `subsite.maindomain.com`)
- Requires a wildcard DNS record (`*.maindomain.com`) pointing to the server.
- Requires wildcard SSL certificate or a wildcard-capable SSL provisioner.
- More common for hosting-as-a-service or SaaS-style networks.

**Subdirectory network** (e.g., `maindomain.com/subsite/`)
- Simpler DNS setup — no wildcard required.
- Easier SSL configuration.
- More common for single-organization networks.

**Domain-mapped network** (e.g., subsite uses `differentdomain.com`)
- See Domain Mapping section below.

---

## Network-Activated Plugins vs. Site-Specific Plugins

This distinction is critical for troubleshooting plugin conflicts on Multisite.

### Network-Activated Plugins

- Activated from **Network Admin > Plugins**.
- Active on **every subsite in the network** — subsite admins cannot deactivate them.
- Stored in the `wp_sitemeta` table under `active_sitewide_plugins`.
- Affect all sites simultaneously. A bug in a network-activated plugin affects every site on the network.

### Site-Specific Plugins

- Activated from an individual subsite's **wp-admin > Plugins**.
- Active only on that subsite.
- Stored in the individual subsite's `wp_X_options` table under `active_plugins` (where X is the site ID).
- Subsite admins can activate/deactivate site-specific plugins only if the Network Admin has enabled this in **Network Admin > Settings > Network Settings > "Plugins" checkbox** ("Allow site administrators to manage plugins for their individual sites").

### Implication for Troubleshooting

- If an issue affects ALL subsites: suspect a network-activated plugin, the theme (if network-activated), a `wp-config.php` change, or a server-level issue.
- If an issue affects ONE subsite: suspect a site-specific plugin, the subsite's theme, or subsite-specific configuration in `wp_X_options`.
- When testing conflicts, you must deactivate at both levels. Deactivating a network-activated plugin from a subsite's admin is not possible — it must be done from Network Admin.

---

## How Plugin Conflicts Work Differently in Multisite

### Conflict Scope

On a single-site install, a plugin conflict affects one site. On Multisite, a conflict in a network-activated plugin can simultaneously break every subsite on the network. This raises the stakes significantly.

### Conflict Isolation Challenge

Standard conflict testing (deactivate all > reactivate one by one) is more complex because:
1. You have two plugin lists to manage (network-activated and site-specific).
2. Deactivating all network-activated plugins affects every subsite — this may be unacceptable on a live network.
3. On large networks, testing must be done on a staging clone or an individual test subsite.

### Safe Conflict Testing Strategy

1. **Use a staging environment.** On Multisite, never perform conflict testing on a live production network if the issue is not already breaking it.
2. **Create a test subsite.** Network Admin > Sites > Add New. Use this subsite for all conflict testing — it is isolated from production subsites.
3. **Use the Health Check & Troubleshooting plugin.** This plugin's Troubleshooting Mode activates a sandbox that only you (as the logged-in admin) see, without affecting visitors or other subsites.
4. When testing network-activated plugins: deactivate one at a time from Network Admin > Plugins and test the affected subsite. Re-activate before moving to the next.

---

## Correct Way to Test — Network Level vs. Subsite Level

### Determine the Issue Scope First

Before any testing, establish:
- Does the issue affect all subsites or just one?
- Is the issue visible to logged-out visitors, logged-in site admins, or only the Super Admin?
- Did the issue start after a network-wide change or a subsite-specific change?

### Network-Level Testing

Test from the **Network Admin**:
- Network Admin > Sites — check if the affected site is listed, its status, and its settings.
- Network Admin > Plugins — review what is network-activated.
- Network Admin > Themes — review what is network-enabled.
- Network Admin > Settings — check registration settings, upload limits, and other network options.

### Subsite-Level Testing

Test from the **individual subsite's wp-admin**:
- Subsite wp-admin > Plugins — review site-specific active plugins.
- Subsite wp-admin > Appearance > Themes — review active theme.
- Subsite wp-admin > Settings — review subsite-specific options.

### Switching Between Sites (Super Admin Convenience)

As a Super Admin, you can switch between subsites quickly:
- Network Admin > Sites > hover over a site name > click **Dashboard** to enter that subsite's wp-admin directly.
- The admin bar shows "My Sites" — click to switch between subsites without logging out.

---

## Database Structure Differences

Understanding Multisite's database schema is essential for direct database troubleshooting.

### Table Naming Convention

On a standard single-site install, WordPress uses tables like `wp_options`, `wp_posts`, `wp_users`.

On Multisite:
- **Site 1 (root site):** Uses the standard prefix — `wp_options`, `wp_posts`, `wp_postmeta`, etc.
- **Site 2:** `wp_2_options`, `wp_2_posts`, `wp_2_postmeta`, `wp_2_usermeta`, etc.
- **Site N:** `wp_N_options`, `wp_N_posts`, `wp_N_postmeta`, etc.

The number in the table name is the **blog ID** (site ID), which corresponds to the ID in `wp_blogs`.

### Network-Level Tables (No Per-Site Prefix)

These tables are shared across the entire network:
- `wp_users` — All users for the entire network (one row per user).
- `wp_usermeta` — User meta for all users (capabilities are stored per-site using site-specific meta keys).
- `wp_blogs` — Registry of all subsites (blog_id, domain, path, registered date, active status).
- `wp_sitemeta` — Network-wide options (equivalent of `wp_options` for the network).
- `wp_site` — Network definition (typically one row; supports multiple networks with WordPress MU Domain Mapping).
- `wp_registration_log` — User registration history.
- `wp_signups` — Pending user/site registrations awaiting activation.

### Practical Database Troubleshooting

**To find a subsite's blog ID:**
```sql
SELECT blog_id, domain, path FROM wp_blogs WHERE domain LIKE '%subsitename%';
```

**To check a subsite's active plugins:**
```sql
SELECT option_value FROM wp_2_options WHERE option_name = 'active_plugins';
```
(Replace `2` with the actual blog ID.)

**To check network-activated plugins:**
```sql
SELECT meta_value FROM wp_sitemeta WHERE meta_key = 'active_sitewide_plugins';
```

**To check user capabilities on a specific subsite:**
```sql
SELECT meta_value FROM wp_usermeta WHERE user_id = 5 AND meta_key = 'wp_2_capabilities';
```

---

## File Permission Considerations

File permissions on Multisite are the same as single-site WordPress (files: 644, directories: 755), but there are additional considerations.

### Uploads Directory

On Multisite, each subsite gets its own uploads folder:
- Single site: `wp-content/uploads/`
- Multisite site 1 (root): `wp-content/uploads/` (may also use `wp-content/uploads/sites/1/`)
- Multisite site 2: `wp-content/uploads/sites/2/`
- Multisite site N: `wp-content/uploads/sites/N/`

If a subsite cannot upload files:
1. Check that `wp-content/uploads/sites/` exists and is writable.
2. Check that the per-site directory (e.g., `sites/3/`) exists with correct permissions.
3. WordPress should create these directories automatically, but permission issues on the parent folder can prevent this.

### Plugin and Theme Files

All subsites share the same `wp-content/plugins/` and `wp-content/themes/` directories. A plugin installed at the network level is available to all subsites — there is no per-site plugin installation. File permission issues in these directories affect the entire network.

### wp-config.php

There is one `wp-config.php` for the entire network. A change to `wp-config.php` affects every subsite. Treat `wp-config.php` changes on Multisite with the same caution as network-wide changes.

---

## Domain Mapping Issues

Domain mapping allows subsites to use custom domains (e.g., `clientdomain.com` instead of `network.com/subsite/`).

### How Domain Mapping Works

- Historically required a plugin (WordPress MU Domain Mapping, Mercator, or similar).
- Since WordPress 4.5+, domain mapping is partially supported natively via the `wp_blogs` table (`domain` and `path` columns).
- WP Engine and other managed hosts have their own domain mapping tools built into their portals.

### Common Domain Mapping Issues

**SSL certificate mismatch**
- Custom-mapped domains each require their own SSL certificate, or a wildcard certificate that covers them.
- Symptoms: browser security warning on the mapped domain only.
- Fix: provision SSL for the custom domain via the host's SSL tool.

**DNS not propagated**
- The mapped domain's DNS A record must point to the server's IP.
- Symptoms: "Site not found" or "DNS_PROBE_FINISHED_NXDOMAIN" on the mapped domain.
- Fix: correct DNS record + propagation time (up to 48 hours).

**`COOKIE_DOMAIN` misconfiguration**
- If `COOKIE_DOMAIN` is defined in `wp-config.php`, it can prevent login on mapped subdomains.
- Symptoms: login loop or session lost after login on a specific mapped domain.
- Fix: remove or update `COOKIE_DOMAIN` in `wp-config.php`.

**Incorrect `siteurl` / `home` in the database**
- A subsite's `siteurl` and `home` in `wp_N_options` must match the mapped domain.
- Check: `SELECT option_name, option_value FROM wp_2_options WHERE option_name IN ('siteurl','home');`
- Mismatch causes redirect loops or broken admin links.

**Redirect loops on mapped domains**
- Often caused by SSL enforcement rules (HTTPS redirect) conflicting with how the domain is mapped.
- Test with the mapping plugin temporarily deactivated on a test subsite.

---

## Network Admin Tools for Troubleshooting

### Network Admin > Sites

- List all subsites with their domain, path, registered date, and status (active/inactive/spam/deleted).
- **Edit** a site to view and directly modify: site URL, blog ID, registration details, theme, and individual `wp_N_options` values.
- **Delete** a site from here (removes all its database tables and files).
- **Visit** a site's frontend or **Dashboard** to enter its wp-admin.

### Network Admin > Users

- View all users across the network.
- Assign or revoke Super Admin status.
- See which sites a user belongs to.

### Network Admin > Themes

- **Network Enable** a theme to make it available for subsites to activate.
- **Network Activate** a theme to force it as active on all subsites (less common).

### Network Admin > Plugins

- **Network Activate** a plugin to force it active on all subsites.
- **Deactivate** a network-activated plugin to remove it from all subsites simultaneously.

### Network Admin > Settings

- Key settings for troubleshooting:
  - **Registration Settings** — who can register new sites/users.
  - **Upload Settings** — upload file size limits and allowed file types per subsite.
  - **Menu Settings** — whether subsite admins can manage their own plugins.

---

## Common Multisite-Specific Errors

### "Sorry, you are not allowed to access this page"
- Most common cause: a user is trying to access Network Admin without Super Admin status.
- Check: `wp_usermeta` row with `meta_key = 'wp_user_level'` or verify `is_super_admin()` for the user.
- Also triggered when a network-activated plugin or theme is missing or corrupted.

### Login Loop / Cannot Stay Logged In Across Subsites
- Cause: `COOKIE_DOMAIN` or `COOKIEPATH` misconfigured in `wp-config.php`, or domain mismatch between subsite domain and WordPress cookie domain.
- Multisite uses shared cookies across the network. Cookie domain must be compatible with all subsite URLs.

### "No site found for this domain"
- WordPress cannot match the incoming domain/path to any entry in `wp_blogs`.
- Causes: DNS pointing to the wrong server, a domain mapped to a deleted subsite, or the site is marked inactive/spam in `wp_blogs`.
- Fix: check `wp_blogs` for the domain, confirm `active = 1`, correct the domain entry if wrong.

### Permalink / 404 Issues on Subsites
- Subdirectory networks: rewrite rules must account for subsite paths. After adding subsites, always re-save permalink settings (each subsite's Settings > Permalinks > Save Changes).
- Subdomain networks: ensure wildcard DNS is active.

### Plugin Behaves Differently on Some Subsites
- The plugin likely reads from `wp_N_options` and different subsites have different stored option values.
- The plugin may not be multisite-aware and stores data only in the root site's `wp_options`.

### Upload Fails on a Subsite
- Check upload size limit: Network Admin > Settings > Upload Settings.
- Check directory permissions on `wp-content/uploads/sites/N/`.
- Some file types may be blocked at the network level but allowed on single sites.

### "The link you followed has expired" on Plugin/Theme Install
- Nonce expiry or permission issue. On Multisite, plugin installation must go through Network Admin.
- Subsite admins cannot install plugins — this must be done by a Super Admin from Network Admin.

---

## Checklist Modifications for Multisite

Apply these adjustments when troubleshooting on a WordPress Multisite network:

### Before You Begin
- Establish: is this a subdomain or subdirectory network?
- Establish: does the issue affect all subsites, some subsites, or one specific subsite?
- Confirm the customer's admin role: are they a Super Admin or a subsite Administrator? (Subsite Admins cannot access Network Admin.)
- Get the blog ID of the affected subsite if the issue is site-specific.

### Plugin Conflict Testing
- Check both plugin lists: Network Admin > Plugins (network-activated) AND the subsite's wp-admin > Plugins (site-specific).
- If the issue is network-wide: start by testing network-activated plugins.
- If the issue is site-specific: start by testing site-specific plugins on that subsite, then test network-activated plugins.
- Strongly recommend using a staging copy of the network for conflict testing.
- Use the Health Check & Troubleshooting plugin's Troubleshooting Mode to sandbox testing to your own session.

### Theme Testing
- Themes can be network-enabled (available to subsites) or network-activated (forced on all subsites).
- To switch a subsite's theme for testing: the theme must first be network-enabled in Network Admin > Themes.
- If a network-activated theme is the suspect, testing requires switching subsites to a different theme from their individual wp-admin.

### Database Investigation
- Always use the correct table prefix for the affected subsite (`wp_N_` where N is the blog ID).
- Do not edit the root `wp_options` when the issue is on a subsite — edit `wp_N_options`.

### Cache Purging
- On Multisite with host-level caching, purge caches for each affected subsite separately (on some hosts, a single purge clears all subsites; on others, each subsite has its own cache).
- Object cache (`wp_cache`) on Multisite: many caching plugins cache data per blog ID — verify the cache implementation is multisite-aware.

### When to Escalate
- Network-wide data loss or corruption affecting multiple subsites' tables.
- Domain mapping DNS issues that require host-level DNS management.
- SSL certificate provisioning for custom-mapped domains.
- Super Admin access has been lost and cannot be recovered through normal admin UI — requires direct database access to grant Super Admin status.
- Host-level restrictions that prevent Multisite from functioning correctly (some shared hosts require additional configuration or do not support wildcard subdomains for subdomain networks).
