#!/usr/bin/env python3
import os, pathlib, shlex, shutil, subprocess, sys

DEFAULT_HOMEDIR = pathlib.Path(__file__).resolve().parent


def parse_bool(val: str, default: bool = False) -> bool:
    if not val:
        return default
    v = val.strip().lower()
    if v in ("false", "0", "no", "off"):
        return False
    if v in ("true", "1", "yes", "on"):
        return True
    return default


def load_global_keys(homedir: pathlib.Path = DEFAULT_HOMEDIR):
    gk_file = homedir / "global_keys"
    locked_map = {}
    exec_map = {}
    all_entries = []
    if not gk_file.is_file():
        return locked_map, exec_map, all_entries

    for raw in gk_file.read_text(encoding="utf-8", errors="replace").splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        parts = [p.strip() for p in line.split("|")]
        if len(parts) < 5:
            continue
        icon = parts[0] or "🌐"
        key = parts[1]
        name = parts[2]
        desc = parts[3]
        script = parts[4]
        caselock = parse_bool(parts[5] if len(parts) > 5 else "", default=True)

        entry = {
            "icon": icon,
            "key": key,
            "name": name,
            "desc": desc,
            "script": script,
            "caselock": caselock,
        }
        all_entries.append(entry)

        exec_map[key] = entry
        locked_map[key] = entry
        if caselock and key.isalpha():
            exec_map[key.lower()] = entry
            exec_map[key.upper()] = entry
            locked_map[key.lower()] = entry
            locked_map[key.upper()] = entry

    return locked_map, exec_map, all_entries


def parse_header_and_info(f: pathlib.Path):
    data = {}
    info = {}
    lines = f.read_text(encoding="utf-8", errors="replace").splitlines()
    has_block = any("# --- MENU INIT ---" in ln for ln in lines)
    mode = None

    for raw in lines:
        s = raw.strip()
        if s == "# --- MENU INIT ---":
            mode = "init"
            continue
        if s == "# --- END INIT ---":
            mode = None
            continue
        if s == "# --- INFO ---":
            mode = "info"
            continue
        if s == "# --- END INFO ---":
            mode = None
            continue

        if has_block:
            if mode == "init":
                clean = s[1:].strip() if s.startswith("#") else s
                if "=" in clean:
                    k, v = clean.split("=", 1)
                    data[k.strip().upper()] = v.strip()
            elif mode == "info":
                clean = s[1:].strip() if s.startswith("#") else s
                if "=" in clean:
                    k, v = clean.split("=", 1)
                    if v.strip():
                        info[k.strip()] = v.strip()
        else:
            if not s or s.startswith("#"):
                continue
            if "=" in s:
                k, v = s.split("=", 1)
                data[k.strip().upper()] = v.strip()

    return data, info


def verify_file(
    f: pathlib.Path,
    parent_workdir: str = "",
    parent_ssh: str = "",
    homedir: pathlib.Path = DEFAULT_HOMEDIR,
):
    if not f.is_file():
        return False, "ERR-00|Missing file|File does not exist", {}

    locked_map, _, _ = load_global_keys(homedir)
    data, info = parse_header_and_info(f)

    key = data.get("KEY", "").strip()
    name = (data.get("NAME") or data.get("TITLE") or "").strip()
    raw_script = (data.get("SCRIPT") or data.get("ACTION") or "").strip()

    if not key:
        return False, "ERR-01|Missing KEY=|KEY= is mandatory (use KEY=* for auto-numbered 1-9 lists)", data
    if not name:
        return False, "ERR-01|Missing NAME=|NAME= is mandatory", data

    if not raw_script:
        if f.name == ".init":
            raw_script = f"menu {f.parent.relative_to(homedir)}"
        else:
            raw_script = "self"

    icon = data.get("ICON", "").strip() or ("📁" if f.name == ".init" else "🔹")
    desc = data.get("DESC", "").strip()
    wdir = data.get("WORKDIR", "").strip()
    ssh_target = data.get("SSH", "").strip() or parent_ssh
    sort_mode = data.get("SORT", "").strip().lower()
    auth = data.get("AUTH", "").strip().lower()
    is_global = parse_bool(data.get("GLOBAL", ""), default=False)
    is_hidden = parse_bool(data.get("HIDDEN", ""), default=False)
    showin = data.get("SHOWIN", "").strip().strip("/")
    local_caselock = parse_bool(data.get("CASELOCK", ""), default=True)

    if is_global:
        if key not in locked_map:
            return (
                False,
                f"ERR-02|Unregistered GLOBAL=true key ({key})|Add KEY={key} to global_keys first",
                data,
            )
    elif key != "*" and f.name != "A-all.item":
        if key in locked_map:
            owner = locked_map[key]
            if owner["key"] != key and (not owner["caselock"]) and (not local_caselock):
                pass
            else:
                return (
                    False,
                    f"ERR-03|Global key conflict ({key})|Global key used for [{owner['name']}] — {owner['desc']}",
                    data,
                )

    if wdir and not ssh_target:
        exp_wdir = os.path.expanduser(wdir.replace("$HOMEDIR", str(homedir)).replace("$SU_ROOT", str(homedir)))
        wpath = pathlib.Path(exp_wdir)
        if not wpath.is_absolute():
            wpath = (homedir / wpath).resolve()
        if not wpath.is_dir():
            return False, f"ERR-04|Missing WORKDIR|Directory not found: {wpath}", data

    if showin:
        showin = showin.strip("/")
        if not (homedir / showin).is_dir():
            return False, f"ERR-05|Missing SHOWIN menu dir|Directory not found: {homedir / showin}", data

    s_clean = raw_script
    if s_clean.startswith("run "):
        s_clean = s_clean[4:].strip()
    if s_clean.startswith("menu "):
        rel_sub = s_clean[5:].strip().strip("/")
        s_clean = f"menu {rel_sub}"
        sub_dir = (homedir / rel_sub).resolve()
        if not rel_sub or not sub_dir.is_dir():
            return False, f"ERR-05|Missing submenu dir|Directory not found: {sub_dir}", data
    elif (homedir / s_clean.strip("/")).is_dir():
        rel_sub = s_clean.strip("/")
        s_clean = f"menu {rel_sub}"
    elif s_clean != "self":
        argv = shlex.split(s_clean)
        if not argv:
            return False, "ERR-06|Empty SCRIPT|SCRIPT= cannot be empty", data
        bin_str = os.path.expanduser(argv[0].replace("$HOMEDIR", str(homedir)).replace("$SU_ROOT", str(homedir)))
        bin_p = pathlib.Path(bin_str)
        if not bin_p.is_absolute() and "/" in bin_str:
            bin_p = (homedir / bin_p).resolve()
            bin_str = str(bin_p)
        if not ((bin_p.is_file() and os.access(bin_p, os.X_OK)) or shutil.which(bin_str)):
            return False, f"ERR-07|Executable not found|Command/script not found or not executable: {bin_str}", data
        if bin_str.endswith(".fish") and bin_p.is_file():
            if subprocess.run(["fish", "-n", str(bin_p)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode != 0:
                return False, f"ERR-08|Fish syntax error|fish -n failed on: {bin_str}", data
    else:
        first_line = f.read_text(encoding="utf-8", errors="replace").splitlines()[:1]
        shebang = first_line[0] if first_line else ""
        if "fish" in shebang:
            if subprocess.run(["fish", "-n", str(f)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode != 0:
                return False, f"ERR-08|Fish syntax error|fish -n failed on: {f.name}", data
        elif "python" in shebang:
            if subprocess.run(["python3", "-m", "py_compile", str(f)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode != 0:
                return False, f"ERR-09|Python syntax error|py_compile failed on: {f.name}", data

    eff_wdir = wdir or parent_workdir or str(f.parent)

    meta = {
        "file": f.name,
        "path": str(f),
        "key": key,
        "is_auto": (key == "*"),
        "is_global": is_global,
        "is_hidden": is_hidden,
        "showin": showin,
        "icon": icon,
        "name": name,
        "desc": desc,
        "script": s_clean,
        "workdir": eff_wdir,
        "ssh": ssh_target,
        "sort": sort_mode,
        "auth": auth,
        "caselock": local_caselock,
        "info": info,
    }
    return True, "", meta


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: verify.py <path-to-.init-or-.item>")
        sys.exit(2)
    ok, err, _ = verify_file(pathlib.Path(sys.argv[1]))
    if ok:
        print("OK")
        sys.exit(0)
    print(err)
    sys.exit(1)
