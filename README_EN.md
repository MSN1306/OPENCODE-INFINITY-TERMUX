# OpenCode Infinite for Termux / Android

**Official Repository:** https://github.com/MSN1306/OPENCODE-INFINITY-TERMUX  
**Credits:** Developed and adapted by **DJ M.S.N.**  
Based on [OpenCode Infinite (jekooo)](https://gitlab.com/jekooo/opencode-infinite), adapted to run on Termux and shared as a public repository.

---

## 📦 What's in this folder

| File/Folder | Function |
|---|---|
| `app/opencode-infinite.sh` | Main launcher (bash). Manages egress, rotation, probe, resume and auto-update. |
| `ctl-infinite.sh` | Rotator control with IP via Tor/Privoxy (start/stop/status/rotate). |
| `config.env.example` | Configuration template. Copy to `config.env` and adjust for your Termux. |
| `privoxy.conf` | Privoxy configuration (HTTP → Tor SOCKS bridge). |
| `themes/` | Launcher themes. |
| `install-termux.sh` | Automatic installation on Termux (dependencies + opencode). |
| `setup-termux.sh` | Automatic adaptation of OpenCode Infinite to Termux/OpenCode. |
| `COMANDOS_MANUAIS.txt` | Step-by-step manual installation (Portuguese). |
| `COMANDOS_COPIAR_COLAR.txt` | Copy-paste commands for Termux (Portuguese). |
| `.gitignore` | Ignores logs, pids, Tor cache, and device state. |
| `README.md` | This file (Portuguese version). |
| `README_EN.md` | English version (this file). |

---

## 🚀 Quick Installation on Termux

### 1. Install Termux (if you don't have it)

Use the official APK in the folder:
`/storage/emulated/0/OPENCODE INFINITY TERMUX BY DJ M.S.N/termux-app_v0.118.3_arm64-v8a.apk`

After installing, open Termux and run:
```bash
termux-setup-storage
```

### 2. Clone the repository (NO login, NO password)

The repository is **public**. Anyone can download without registration:

```bash
pkg update && pkg upgrade -y
pkg install git curl wget tor privoxy nodejs -y

git clone https://github.com/MSN1306/OPENCODE-INFINITY-TERMUX.git
cd OPENCODE-INFINITY-TERMUX
```

Or use the ready script:

```bash
./baixar.sh
```

> No username or password is required to download.
> Only the repository owner needs a token to **push** updates.

### 3. Give permissions to scripts

```bash
chmod +x install-termux.sh setup-termux.sh app/opencode-infinite.sh ctl-infinite.sh
```

### 4. Install OpenCode CLI and dependencies

```bash
./install-termux.sh
```

This script installs:
- `git curl wget tor privoxy nodejs openssl`
- `npm install -g @opencode/opencode` (OpenCode CLI)

### 5. Automatic adaptation to Termux

```bash
./setup-termux.sh
```

This script:
- Detects the `opencode` binary path
- Generates `config.env` from `config.env.example`
- Sets absolute Termux paths (`/data/data/com.termux/...`)
- Tests if Tor and Privoxy are working

### 6. Start OpenCode with IP rotation

**Option A — Interactive launcher (recommended first time):**
```bash
./app/opencode-infinite.sh
# Choose TOR when asked for egress
```

**Option B — Start directly with Tor/Privoxy:**
```bash
./ctl-infinite.sh start
```

---

## 🔧 Control Scripts

### ctl-infinite.sh (rotator with Tor/Privoxy)

```bash
./ctl-infinite.sh start   # starts Tor + Privoxy + OpenCode with Tor IP
./ctl-infinite.sh stop    # stops everything
./ctl-infinite.sh status  # shows current IP and if it's active
./ctl-infinite.sh rotate-ip  # forces IP rotation + restarts OpenCode
```

### app/opencode-infinite.sh (complete launcher)

```bash
./app/opencode-infinite.sh          # interactive start (asks for egress)
./app/opencode-infinite.sh --egress tor   # starts directly with TOR
./app/opencode-infinite.sh --help       # available options
```

---

## ⚙️ Automatic Adaptation (setup-termux.sh)

The `setup-termux.sh` script adapts OpenCode Infinite to your Termux/OpenCode:

- Detects the `opencode` binary path
- Generates `config.env` from `config.env.example`
- Sets absolute paths for Termux (`/data/data/com.termux/...`)
- Tests if Tor and Privoxy are working
- Confirms Privoxy HTTP port (8118) used by OpenCode

Run whenever you change device or reinstall Termux:

```bash
./setup-termux.sh
```

---

## 🌐 How IP Rotation Works

1. The launcher starts **Tor** (SOCKS 9050) and **Privoxy** (HTTP 8118).
2. OpenCode starts with `HTTP_PROXY/HTTPS_PROXY` pointing to `127.0.0.1:8118`.
3. When OpenCode hits a **usage limit/rate limit**, the launcher detects it in the log, requests a new IP from Tor (`SIGNAL NEWNYM`), and restarts OpenCode with the new IP.
4. The chat is automatically resumed with the `RESUME_MSG` message (default: `continue`).

Egress modes:
- **WARP** — uses Cloudflare WARP (requires `warp-cli`)
- **TOR** — uses Tor + Privoxy local (default in this adaptation)
- **PROXY** — uses a list of public HTTP proxies
- **NONE** — no rotation, direct connection

---

## 🛡️ Security

⚠️ **Never commit** `config.env`, `*.pid`, `*.lock`, `tor/` or logs. They contain your device data.

Always use `config.env.example` as a base and add `config.env` to `.gitignore` (already included).

---

## 🤝 Contributing

1. Fork this repository
2. Create a branch: `git checkout -b my-improvement`
3. Make your changes and test on Termux
4. Open a Pull Request

---

## 📄 License

Free to use and share. Keep credits to the original OpenCode Infinite project (jekooo) and OpenCode.

---

## 📬 Support

- Termux issues → open an Issue in this repository
- OpenCode issues → official docs: https://opencode.ai
- IP rotation issues → check `launcher.log`, `tor.log` and `opencode-monitor.log`

---

**Credits:** Developed and adapted by **DJ M.S.N.**
