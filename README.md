# Command Center (system-update) - v26.12.1

**Command Center** is a fast, lightweight terminal dashboard that turns your scripts, SSH servers, backups, and everyday tools into a clean, single-keypress menu.

Whether you want a simple launcher for everyday commands or you are a power user organizing dozens of automation scripts, Command Center works right out of the box with **zero external Python libraries** and **no hardcoded paths**.

---

## Why Use Command Center?

- **Install It Anywhere:** Place the folder anywhere (`~/command-center`, `~/Projects/command-center`, `/opt/command-center`, etc.). `~/.config/system-update` is recommended if you use it as your personal daily hub, but the app automatically detects its location from any folder.
- **Drop-In Folders & Scripts:** Create a folder with a `.init` file to add a submenu, or drop a single `.item` file to add a runnable command.
- **Smart Local & SSH Tools (`T` & `F`):** Press `T` to drop into a terminal in the selected item `WORKDIR=`, or `F` to open your CLI file manager (`lf`, `yazi`, `ranger`, or `mc`) in that folder. If `SSH=user@host` is set, both `T` and `F` connect directly over SSH into that remote folder.
- **Manage Without Leaving the Menu:** `+` creates a new item or submenu from template, `E` edits in `$EDITOR`, `I` opens the Info Card (`# --- INFO ---` notes), `H` hides/unhides items, and `Del` + `Ctrl+Z` moves deleted items to `.trash/` with undo.
- **SSH & Encrypted API Key Vault (`S`):** Store SSH hosts, generate `ed25519` keys, encrypt API keys with AES-256 (`gpg`), and export API keys to shell environment variables (`vault/api-env.fish`).
- **Fork-Friendly Self-Updater (`update.yaml`):** Check for and install updates from GitHub, or point `update.yaml` to your own fork.

---

## Requirements

See `requirements.txt`:
- **Python** `>= 3.10` (standard library only - no `pip install` needed)
- **Fish Shell** `>= 3.6`
- **GnuPG (`gpg`)** (for AES-256 API key vault encryption)
- **OpenSSH (`ssh`, `ssh-keygen`)** (for remote SSH connections and key generation)
- **Optional CLI File Manager:** `lf` (recommended), `yazi`, `ranger`, or `mc`

---

## Quick Start

```fish
# 1. Clone into any directory (~/.config/system-update recommended for personal daily use)
git clone <your-repo-url> ~/.config/system-update

# 2. Restrict permissions on your private key vault
chmod 700 ~/.config/system-update/vault ~/.config/system-update/vault/ssh ~/.config/system-update/vault/api

# 3. Optional: Symlink into your PATH so you can launch from anywhere
mkdir -p ~/.local/bin
ln -sfn ~/.config/system-update/system-update ~/.local/bin/system-update

# 4. Verify and launch
system-update --version
system-update --verify
system-update
```

---

## Keyboard Controls

| Key | Action |
| :--- | :--- |
| `Up` / `Down` + `Enter` | Move highlight bar and run selected item or submenu |
| `1-9` or Hotkey | Trigger a menu item immediately with a single keypress |
| `Left` / `Right` or `<` / `>` | Switch pages when a menu has more than 9 items |
| `Backspace` | Go back one menu level |
| `A` | Run `A-all.item` bulk action (when available in current menu) |
| `E` | Edit highlighted `.item` or `.init` file in `$EDITOR` |
| `F` | Open CLI file manager in active `WORKDIR` (local or over `SSH=`) |
| `H` | Toggle `HIDDEN=true/false` on highlighted item |
| `I` | Open Info Card (metadata + `# --- INFO ---` notes) |
| `M` | Open built-in Man Pages / Documentation menu |
| `S` | Open SSH & Keys (SSH hosts, SSH keys, and encrypted API key vault) |
| `T` | Open interactive terminal in active `WORKDIR` (local or over `SSH=`) |
| `+` | Create a new `.item` or `.init` submenu from template |
| `Del` / `Ctrl+Z` | Move highlighted item to `.trash/` (with `[y/N]` prompt) / Undo last delete |
| `Q` | Quit Command Center |

---

## CLI Flags

- `system-update --version` : Print app name and version (`26.12.1`)
- `system-update --verify` : Validate `config.yaml`, `global_keys`, `.init`, and `*.item` files
- `system-update --check-update` : Check remote repo (configured in `update.yaml`) for updates
- `system-update --update` : Create a backup snapshot and pull the latest release
- `system-update --clear-cache` : Clear persistent registry cache (`~/.cache/command-center/`)
- `system-update --config <path>` : Launch with an alternate `config.yaml`

---

## Configuration (`config.yaml` & `update.yaml`)

- **`config.yaml`**: Controls `APP_NAME`, `HOMEDIR`, `EDITOR`, `FILEMAN`, `PER_PAGE_LISTING`, `SORT` (`alpha`, `folders_first`, `items_first`), `BORDER_COLOR`, `CACHE_ENABLED`, and optional `AUTH_HOOK` (see `lib/auth-gate.example.fish` for a hardware Smart Card + PIN example).
- **`update.yaml`**: Controls self-updates (`ENABLED`, `REPO_URL`, `REMOTE`, `BRANCH`, `AUTO_BACKUP`). Set `REPO_URL` to your fork URL to track your own releases.

---

## License & Attribution

- **Copyright (c) 2026 Joseph West (`FranticG`)**
- Licensed under the **PolyForm Noncommercial License 1.0.0** - see `LICENSE` for full terms and `THIRD_PARTY_LICENSES.md` for external tool licenses.
- Free to use, copy, modify, and share for noncommercial purposes with attribution retained. Selling or commercial redistribution is prohibited without written permission.
