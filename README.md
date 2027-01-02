<h1 align="center">KhControlPanel</h1>

<p align="center"><strong>Hosting control panel for the modern web</strong><br>
Built-in web terminal and one-click phpMyAdmin for every user, out of the box.</p>

---

## What this is

KhControlPanel is a rebranded distribution of the panel codebase (version 1.11.0-alpha).
Every feature of the original
panel is kept: web and DNS management, mail, databases, cron, backups, firewall,
file manager, statistics and the API.

On top of that, this build ships:

| Area       | Change                                                                                                                                   |
| ---------- | ---------------------------------------------------------------------------------------------------------------------------------------- |
| Branding   | Panel name, footer, login page, page titles, favicon and logo replaced with KhControlPanel                                               |
| Branding   | New logo set (`logo.svg`, `logo-header.svg`, `logo-mark.svg`, `logo.png`) and a new favicon                                              |
| Branding   | Login and panel background images wired into all four themes (default, dark, flat, vestia)                                               |
| Terminal   | The built-in web terminal is **enabled by default** at install time                                                                      |
| Terminal   | Users created by the administrator now get a real shell, so the terminal works for them, not only for admin                              |
| Terminal   | New helper script `v-add-sys-web-terminal-all-users` enables the terminal for every existing account                                     |
| phpMyAdmin | Single sign-on is **enabled by default**, so every user opens phpMyAdmin from the DB page already signed in with their own database user |
| phpMyAdmin | The phpMyAdmin button is available on the DB page for every user with a MySQL database                                                   |

## Requirements

Debian 11/12/13 or Ubuntu 22.04/24.04, a clean server, root access, x86_64 or arm64.

## Install

```bash
# from the root of this repository
cd install
bash hst-install.sh --hostname panel.example.com --email you@example.com --password 'YourStrongPass' --interactive yes
```

Use `bash hst-install-debian.sh --help` (or `hst-install-ubuntu.sh`) to see every flag.
Useful ones for this build:

```bash
--web-terminal yes # default is now yes
--api yes          # required for phpMyAdmin single sign-on
```

The installer prints the panel URL and the admin credentials at the end.

## Built-in web terminal

The terminal lives at **Web terminal** in the top bar (`/list/terminal/`) and runs a
real shell as the logged-in user through a WebSocket bridge on port `8085`
(`khcp-web-terminal` service, source in `src/deb/web-terminal/`).

How access works:

1. `WEB_TERMINAL` must be `true` in the panel configuration (the installer now sets this).
2. The user's shell must not be `nologin` (`install/common/packages/*.pkg` now ship `SHELL='bash'`).
3. The session is authenticated against the panel session cookie, then the shell is
   spawned as that user with their home directory.

On an existing installation, run once as root:

```bash
/usr/local/khcontrolpanel/bin/v-add-sys-web-terminal           # install/start the backend
/usr/local/khcontrolpanel/bin/v-add-sys-web-terminal-all-users # turn it on for every user
```

To take terminal access away from a single user:

```bash
/usr/local/khcontrolpanel/bin/v-change-user-shell < user > nologin
```

## phpMyAdmin for every user

`v-add-sys-pma-sso` is executed by the installer, which writes `PHPMYADMIN_KEY` and
installs `khcontrolpanel-sso.php` next to phpMyAdmin. From then on:

- Every user with a MySQL database sees a **phpMyAdmin** button on the DB page.
- The link carries a signed, time-limited token (HMAC-SHA256, IP bound), so the user
  is logged into phpMyAdmin as their own database user without typing a password.
- Optional hardening: enable _Restrict phpMyAdmin to KhControlPanel login_ in
  **Server settings → phpMyAdmin** to block phpMyAdmin's own login form.

On an existing installation: `v-add-sys-pma-sso` (requires the API to be enabled).

## Rebranding notes

- Brand text lives in `APP_NAME` (`/usr/local/khcontrolpanel/conf/khcontrolpanel.conf`) and in the
  templates under `web/templates/`. Change `APP_NAME` any time from
  **Server settings → White label**, or with
  `v-change-sys-config-value APP_NAME "Your Name"`.
- To use your own logo, replace `web/images/logo.svg`, `logo-header.svg`, `logo-mark.svg`,
  `logo.png`, `web/images/favicon.png` and `web/favicon.ico`.
- To use your own backgrounds, replace `web/images/bg-login.jpg` and
  `web/images/bg-panel.jpg` (1920×1080 recommended), then rebuild the CSS with
  `npm install && node build.js`.
- Theme sources are in `web/css/src/themes/`; the compiled files in `web/css/themes/`
  are generated and git-ignored upstream.

### Naming

Everything carries the new name: install path `/usr/local/khcontrolpanel`, config
`/etc/khcontrolpanel/khcontrolpanel.conf`, service `khcontrolpanel.service`, packages
`khcontrolpanel`, `khcp-nginx`, `khcp-php` and `khcp-web-terminal`, system users
`khweb` and `khmail`, and the PHP namespaces `KhControlPanel\` and `Khcontrolpanel\`.

Because the nginx, PHP and web terminal packages now have new names, the upstream apt
repository no longer matches them. Install with the debs built from this tree
(`bash hst-install-ubuntu.sh --with-debs /path/to/debs`, built by
`src/hst_autocompile.sh`) or host your own repository and point `RHOST` in the
installer at it.

The only remaining mentions of the upstream name are the `Copyright:` lines in the
four `src/deb/*/copyright` files, which the GPL requires to stay.

## License

This is a derivative work licensed under **GPL-3.0-or-later**. The original
`LICENSE` file is kept unchanged, and the copyright notices of the original
authors are preserved in the `src/deb/*/copyright` files shipped with this tree.

If you redistribute this build, keep the GPL license text and those copyright
notices intact.
