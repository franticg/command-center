# Third-Party Licenses & External Dependencies

Command Center (`system-update`) uses **zero bundled third-party libraries**—it runs purely on the Python 3 standard library and external system binaries already installed on your OS.

---

## 1. Project License Reference

* **License:** PolyForm Noncommercial License 1.0.0 (`SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0`)
* **Copyright:** Copyright (c) 2026 Joseph West (FranticG)
* **Full Canonical Text:** https://polyformproject.org
* **Summary:** Free to use, copy, modify, and share for personal, educational, and noncommercial purposes provided attribution is retained. Commercial use or sale is prohibited without written permission from the author.

---

## 2. External System Dependencies (Not Bundled)

When installed on your system, Command Center invokes the following standalone open-source tools under their respective upstream licenses:

| Tool | Role in Command Center | Upstream License | Project URL |
| :--- | :--- | :--- | :--- |
| **Python (`>= 3.10`)** | Core TUI engine (`system-update`) & validator (`verify.py`) | Python Software Foundation License (PSF-2.0) | https://python.org |
| **Fish Shell (`>= 3.6`)** | Plugin scripts, syntax verification (`fish -n`), & inline terminal | GNU General Public License v2.0 (GPL-2.0) | https://fishshell.com |
| **GnuPG (`gpg`)** | AES-256 symmetric encryption for `vault/api/` secrets | GNU General Public License v3.0 (GPL-3.0) | https://gnupg.org |
| **OpenSSH (`ssh`, `ssh-keygen`)** | Remote SSH connections & Ed25519 key generation | BSD-style OpenSSH License | https://openssh.com |
| **lf (`lf`)** *(optional)* | Default lightweight CLI file manager (`F) Fileman`) | MIT License | https://github.com |
