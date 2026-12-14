# OpenCode Infinite for Termux / Android

A **bash** launcher that keeps an [OpenCode](https://opencode.ai) chat working when the free-tier allowance runs out. Instead of showing a visible `continue`, it changes the route/exit IP, tests the new route, and **resumes the same conversation** — without closing the TUI.

This is the **Termux (Android)** adaptation of [OpenCode Infinite](https://gitlab.com/jekooo/opencode-infinite), with the **2026-12-13** fixes applied and tested.

**Repository:** https://github.com/MSN1306/OPENCODE-INFINITY-TERMUX<br>
**State:** launcher `linux-0.4.10` + local patches<br>
**Default egress:** `NONE` (system connection, **VPN included**)<br>
**License:** GPL-3.0-or-later (see [LICENSE](LICENSE) and [NOTICE](NOTICE))

---

> ### ✅ Recommended on Android: use a VPN app + `--auto`
>
> Turn on a **VPN app** on your phone (your provider's VPN or a trusted VPN app) and run:
>
> ```bash
> opencodeinf --auto
> ```
>
> `--auto` respects `OC_EGRESS_DEFAULT=NONE` and uses the system connection — **VPN included**, no Tor, no proxy. This is the path that works: Tor exits get `429 FreeUsageLimitError` from the free gateway, while VPN/direct responds normally. No need to pick a route in the menu or restart the service.
>
> **VPN used in testing:** [VPN - Super Unlimited Proxy](https://play.google.com/store/apps/details?id=com.free.vpn.super.hotspot.open) (VPN Super Inc, package `com.free.vpn.super.hotspot.open`). Install it from Google Play; the APK is not redistributed in this repository for licensing and security reasons.

> ### 🔁 When the quota/limit hits: toggle the VPN
>
> 1. **VPN on + quota/limit/429** → **turn the VPN off** and continue on the direct connection. Since `--auto` uses `NONE`, new traffic already uses the direct IP.
> 2. **Quota hit again on the direct connection** → **turn the VPN back on** (preferably another server/country) and continue.
> 3. Repeat the cycle. Do not use Tor for this: Tor exits get `429`.
>
> If the chat does not resume by itself after switching the VPN, use `/restart` in the TUI (restarts only the service, without closing the screen) or close it and run `opencodeinf --auto` again.

---

## Repository contents

| File | Purpose |
|---|---|
| `opencode-infinite.sh` | Main launcher (v0.4.10 + 13 Dec patches). |
| `app/opencode-infinite.sh` | Copy used by the one-command installer. |
| `restaurar-becap.sh` | **Recommended install/restore**: checks MD5, installs dependencies, copies files, syntax-checks, fixes `opencode`. |
| `config.env.example` | Configuration template (`NONE`, `WATCH=1`, `AUTO_ROTATE=1`, `FALLBACK_DIRECT=1`). |
| `oc-ip-rotate` | **Manual** IP tool (`up`, `rotate`, `ip`, `status`, `monitor start\|stop`). Never restarts OpenCode. |
| `opencodeinf` | Launcher shortcut (installed to `~/.local/bin`). |
| `opencodeoc` | Plain `opencode`, no launcher. |
| `opencode-tor` / `-warp` / `-proxy` | Egress preset shortcuts. |
| `privoxy.conf` | HTTP `8118` → Tor SOCKS `9050` bridge. |
| `.bashrc` / `.bash_profile` | Clean shell: no global proxy, no auto-start. |
| `MD5SUMS.txt` | Checksums of restorable files. |
| `app/opencode-infinite-bg.sh` | Background/server mode (reference). |
| `app/instalar-opencode-infinite.sh` | One-command installer. |
| `ctl-infinite.sh` | Legacy rotator — **not restored** (see fixes). |
| `themes/` | Extra launcher themes. |

---

## Requirements

- Updated Termux (`pkg update && pkg upgrade -y`)
- `git`, `curl`, `jq`, `xdg-user-dirs`
- `tor` + `privoxy` (TOR route only; optional for direct use)
- A working `opencode` on Android. On Termux **do not** use `npm i -g @opencode/cli` (`EBADPLATFORM`); use [opencode-bionic](https://github.com/bd-loser/opencode-bionic) — the install scripts already do that.

---

## Recommended install (restore)

```bash
pkg update -y && pkg upgrade -y
pkg install -y git
git clone https://github.com/MSN1306/OPENCODE-INFINITY-TERMUX.git
cd OPENCODE-INFINITY-TERMUX
bash restaurar-becap.sh
```

The script:

1. validates checksums (`md5sum -c MD5SUMS.txt`);
2. installs missing packages via `pkg` (`curl`, `jq`, `xdg-user-dirs`, `tor`, `privoxy`);
3. saves the current setup to `~/opencode-rotator-backups/restore-<date>/`;
4. restores the launcher, `config.env`, `.bashrc`, `.bash_profile`, shortcuts and `privoxy.conf`;
5. runs `bash -n` and `opencodeinf --install` (fixes `OC_REAL` and commands);
6. prints the status and does **not** start an external monitor.

Then turn on the **VPN app** and start it again:

```bash
opencodeinf --auto
```

> `opencodeinf` lives in `~/.local/bin`, already on `PATH` via `.bashrc`.

---

## Manual install

```bash
chmod +x install-termux.sh setup-termux.sh app/opencode-infinite.sh
./install-termux.sh               # dependencies + opencode + config.env
./setup-termux.sh                 # adapt paths to your Termux
./app/opencode-infinite.sh --install   # create opencodeinf/opencodeoc/shortcuts
opencodeinf
```

On first start the menu asks for a route. With `OC_EGRESS_DEFAULT=NONE` (default) it uses the system connection — **VPN included, no proxy**.

### One-command install

```bash
curl -fsSL https://raw.githubusercontent.com/MSN1306/OPENCODE-INFINITY-TERMUX/main/app/instalar-opencode-infinite.sh | bash
```

The installer updates the folder with `git fetch` + `git reset --hard origin/main` (without deleting it), installs dependencies, runs `--install`, and leaves the commands ready.

---

## How it works

1. `opencodeinf` starts OpenCode with the chosen route. In **TOR**, it starts Tor (9050) + Privoxy (8118) and exports the proxy **only to the OpenCode process** (Termux stays direct).
2. The watcher reads the log. On a limit/429 it requests a new IP, restarts **only the service** (`/restart`, same as `opencode service restart`), and resumes the chat. **The TUI never closes.**
3. If the new IP is still limited and `FALLBACK_DIRECT=1`, it tries the **direct connection once** and stays there.
4. If direct is also limited, it stops auto-rotation (writes `watch.stopped`).

### Why the default is NONE

The OpenCode free gateway returns `429 FreeUsageLimitError` for Tor exit IPs (three different exits tested on 2026-12-13). The same model **works directly**. Rotating IPs does not bypass the account limit and only burns attempts.

- 18:29 test: Tor rotation → 429; direct fallback → 429 at that moment (burst limit); two minutes later the same model answered `ok` directly.
- Use TOR for manual tests only: menu → Connection → **TOR**, or `opencodeinf --tor`.

### When the quota hits: toggle the VPN

The free quota may come back when the exit IP changes. The practical cycle is:

| Situation | Action |
|---|---|
| VPN on and a quota/limit/429 appeared | **Turn the VPN off** and continue on the direct connection. |
| The quota hit again on the direct connection | **Turn the VPN back on** (preferably another server/country) and continue. |
| It happened again | Toggle again. Do not use Tor for this. |

`--auto` uses `NONE`, meaning it follows the system connection: turning the VPN on/off changes the IP without picking a route in the menu. If the service stays stuck on the old connection, use `/restart` in the TUI (restarts only the service) or reopen with `opencodeinf --auto`.

> This is a workaround: the quota belongs to the account. Changing the IP may unlock the next usage window, but it does not increase the limit.

---

## Daily use

```bash
opencodeinf              # interactive launcher (recommended)
opencodeinf --auto       # use OC_EGRESS_DEFAULT without asking
opencodeinf --tor        # force Tor for this session
opencodeoc               # plain opencode, no launcher
oc-ip-rotate status      # Tor/IP state (manual)
oc-ip-rotate rotate      # new Tor IP (manual)
```

Presets: `opencode-tor`, `opencode-warp`, `opencode-proxy`.

---

## Configuration (`config.env`)

```bash
cp config.env.example config.env
```

| Key | Default | Purpose |
|---|---|---|
| `OC_EGRESS_DEFAULT` | `NONE` | `ASK`, `WARP`, `TOR`, `PROXY` or `NONE` (direct/VPN). |
| `WATCH` | `1` | Watches the log and resumes the chat on a limit. |
| `AUTO_ROTATE` | `1` | Automatic rotation. |
| `FALLBACK_DIRECT` | `1` | If the new IP fails, try direct once. |
| `RESUME_MSG` | `continue` | Message used to resume. |
| `RESUME_TIMEOUT` | `90` | Wait before resuming (s). |
| `UPDATE_CHECK` | `0` | Disabled on Termux to avoid npm prompt loops. |
| `OC_REAL` | `opencode` path | Set by `--install`/`restaurar-becap.sh`. |

The real `config.env` is not versioned (`.gitignore`); use the example.

---

## Fixes of 2026-12-13

What caused the loop and was removed:

- external `oc-ip-rotate` monitor restarted `opencode service` every ~25 s (`ECONNRESET`, "Failed to drain Session") — **no longer auto-started**;
- global proxy in `.bashrc` (all Termux traffic went through Tor) — removed;
- DJMSN rotator (`ctl-infinite.sh`) without `ctl.sh`/`watchdog.sh`/`providers.json` — **no longer restored**;
- orphan server on port 4096 — terminated;
- `opencodeinf: command not found` in login shells — added `~/.bash_profile`.

Launcher fixes:

- `--auto` respects `OC_EGRESS_DEFAULT=NONE` and uses the system connection (**VPN included**) without switching to TOR/PROXY;
- `ensure_service_route`: when starting in NONE, a shared service that inherited a proxy from a previous session is restarted clean; in TOR/PROXY it only restarts when the proxy differs;
- `soft_restart`: limit/429 restarts **only the service** via `/restart`, keeping the TUI open;
- idempotent `--install` (fixed `cp: ... are the same file`);
- `restaurar-becap.sh` installs missing dependencies and validates `config.env.example` when the real config is absent.

### Tests run (2026-12-13)

| Test | Result |
|---|---|
| `bash -n` on all scripts | OK |
| `egress_up` + `export_proxy` | OK (`http://127.0.0.1:8118`) |
| `egress_new` rotation | OK (IP changed) |
| `service_url` + `service_healthy` | OK |
| `limit_hit`: limit / 429 / context | rotate / ask / noop |
| `soft_restart` with fallback | falls back to direct or stops rotation |
| `opencodeinf --install` | OK (idempotent) |
| `restaurar-becap.sh` | rc=0, MD5 validated, deps installed |
| `--auto` with `NONE` | direct/VPN, no proxy |
| `ensure_service_route` A/B/C | clean restart / no restart / restart with new proxy |
| Real TOR route (tor 0.4.9.18 + privoxy 4.2.0) | bootstrap OK, 8118 bridge, no orphans |
| `md5sum -c MD5SUMS.txt` | OK |

**Pending E2E** (requires closing the TUI): real Tor → 429 → `soft_restart` → `resume_run` → direct fallback; start with VPN in NONE and confirm the service restarts clean; interactive menus/presets; WARP (not installed).

---

## Install layout

| Repo file | Installed to |
|---|---|
| `opencode-infinite.sh` | `~/.config/opencode-infinite/app/opencode-infinite.sh` |
| `config.env` (or example) | `~/.config/opencode-infinite/config.env` |
| `.bashrc` | `~/.bashrc` |
| `.bash_profile` | `~/.bash_profile` |
| `oc-ip-rotate` | `~/.local/bin/oc-ip-rotate` |
| `opencodeinf` + shortcuts | `~/.local/bin/` |
| `privoxy.conf` | `~/.config/opencode-infinite/privoxy.conf` |

Previous files are backed up to `~/opencode-rotator-backups/`.

---

## Security

- **Never** commit `config.env`, `auth.json`, `*.log`, `tor/`, PIDs or locks.
- The original backup's 2.3 MB of historical logs were **not** published.
- No tokens, e-mails or credentials were found in the published files.
- The Tor proxy is exported only to the OpenCode process, never to the whole shell.

---

## Credits and license

- **OpenCode Infinite** — original project by **jeko1107** ([GitLab](https://gitlab.com/jekooo/opencode-infinite)), licensed **GPL-3.0-or-later**. This is an unofficial fork with 12–13 Dec 2026 modifications.
- **Termux adaptation, rotator and integration scripts** — **DJ M.S.N.** (parts originally published under MIT; see [LICENSE-MIT](LICENSE-MIT)).
- **OpenCode** — https://opencode.ai

The combined work is distributed under **GPL-3.0-or-later** (see [LICENSE](LICENSE)). No warranty. Not affiliated with or endorsed by the original authors.

---

## Links

- Repository: https://github.com/MSN1306/OPENCODE-INFINITY-TERMUX
- Issues: https://github.com/MSN1306/OPENCODE-INFINITY-TERMUX/issues
- Original OpenCode Infinite: https://gitlab.com/jekooo/opencode-infinite
- OpenCode: https://opencode.ai
