#!/usr/bin/env fish
# Command Center v26.12.1 — SSH Host, SSH Key & Encrypted API Key Vault Manager

set -l su_root (dirname (dirname (status filename)))
set -l subcmd "$argv[1]"

switch "$subcmd"
    case add-host
        set_color --bold brcyan
        echo "➕ Add New SSH Host"
        set_color normal
        read -P "Host Display Name (e.g. Web-Server-01): " hname
        read -P "SSH Username (e.g. admin): " huser
        read -P "IP or Hostname (e.g. 192.168.1.50): " hip
        read -P "SSH Port [22]: " hport
        read -P "Remote Default Directory [~]: " rwdir
        if test -z "$hport"; set hport "22"; end
        if test -z "$rwdir"; set rwdir "~"; end
        if test -z "$hname" -o -z "$huser" -o -z "$hip"
            echo "❌ Cancelled: Name, user, and host are required."
            exit 1
        end
        set -l slug (string lower -- (string replace -ra "[^a-zA-Z0-9_-]" "-" -- "$hname"))
        set -l dest "$su_root/main/ssh/connect/$slug.item"
        printf "# --- MENU INIT ---
KEY=*
NAME=%s
ICON=🖥️
DESC=SSH %s@%s:%s
SCRIPT=/usr/bin/ssh -p %s %s@%s
WORKDIR=%s
SSH=%s@%s
SHOWIN=
HIDDEN=
GLOBAL=
CASELOCK=
AUTH=
# --- END INIT ---

# --- INFO ---
# Host    : %s
# User    : %s
# Port    : %s
# Notes   : Press [T] for remote shell or [F] for remote file manager
# --- END INFO ---
" "$hname" "$huser" "$hip" "$hport" "$hport" "$huser" "$hip" "$rwdir" "$huser" "$hip" "$hip" "$huser" "$hport" > "$dest"
        echo "✅ Created SSH host plugin: $dest"

    case list-ssh
        set_color --bold yellow
        echo "🔑 Host SSH Keys (~/.ssh & vault/ssh)"
        set_color normal
        echo ""
        echo "── Active ~/.ssh Public Keys ──"
        for pub in $HOME/.ssh/*.pub
            if test -f "$pub"
                echo "  • "(basename "$pub")": "(ssh-keygen -lf "$pub" 2>/dev/null)
            end
        end
        echo ""
        echo "── Vault Managed Keys ($su_root/vault/ssh/) ──"
        set -l vfiles (ls -1 "$su_root/vault/ssh/"*.pub 2>/dev/null)
        if test (count $vfiles) -eq 0
            echo "  (No vault SSH keys stored yet)"
        else
            for vf in $vfiles
                echo "  • "(basename "$vf" .pub)": "(ssh-keygen -lf "$vf" 2>/dev/null)
            end
        end

    case add-ssh
        set_color --bold brcyan
        echo "➕ Generate New Ed25519 SSH Key in Vault"
        set_color normal
        read -P "Key Label (e.g. prod-server, github-deploy): " kname
        set -l slug (string lower -- (string replace -ra "[^a-zA-Z0-9_-]" "-" -- "$kname"))
        if test -z "$slug"
            echo "❌ Cancelled: Key label required."
            exit 1
        end
        set -l kpath "$su_root/vault/ssh/$slug"
        if test -f "$kpath"
            echo "❌ Key $slug already exists in vault/ssh/."
            exit 1
        end
        ssh-keygen -t ed25519 -C "command-center-$slug" -f "$kpath"
        chmod 600 "$kpath"
        chmod 644 "$kpath.pub"
        echo "✅ Created $kpath and $kpath.pub"

    case del-ssh
        set -l vfiles (ls -1 "$su_root/vault/ssh/"*.pub 2>/dev/null)
        if test (count $vfiles) -eq 0
            echo "No managed SSH keys in $su_root/vault/ssh/ to remove."
            exit 0
        end
        echo "Managed SSH Keys in Vault:"
        for vf in $vfiles
            echo "  • "(basename "$vf" .pub)
        end
        echo ""
        read -P "Enter exact key label to move to .trash/: " del_lbl
        set -l priv "$su_root/vault/ssh/$del_lbl"
        if test -z "$del_lbl" -o ! -f "$priv"
            echo "❌ Key not found."
            exit 1
        end
        read -P "⚠️  Remove SSH key [$del_lbl] (recoverable from .trash/)? [y/N]: " cfm
        if contains -- (string lower -- (string trim -- "$cfm")) y yes
            set -l ts (date "+%Y%m%d_%H%M%S")
            mkdir -p "$su_root/.trash"
            mv "$priv" "$su_root/.trash/{$ts}_{$del_lbl}"
            test -f "$priv.pub"; and mv "$priv.pub" "$su_root/.trash/{$ts}_{$del_lbl}.pub"
            echo "🗑️  Moved SSH key [$del_lbl] to .trash/."
        else
            echo "Cancelled."
        end

    case list-api
        set_color --bold yellow
        echo "🛡️  Encrypted API Keys ($su_root/vault/api/)"
        set_color normal
        set -l afiles (ls -1 "$su_root/vault/api/"*.gpg 2>/dev/null)
        if test (count $afiles) -eq 0
            echo "  (No encrypted API keys stored yet)"
        else
            for af in $afiles
                set -l kname (basename "$af" .gpg)
                set -l meta_f "$su_root/vault/api/$kname.meta"
                set -l env_tag ""
                if test -f "$meta_f"
                    set -l ev (grep -E "^ENV_VAR=" "$meta_f" | string replace -r "^ENV_VAR=" "")
                    if test -n "$ev"; set env_tag " -> \$$ev"; end
                end
                echo "  • $kname$env_tag"
            end
        end

    case add-api
        set_color --bold brcyan
        echo "➕ Store Encrypted API Key (AES-256 GPG Vault)"
        set_color normal
        read -P "Key Label (e.g. openai-main): " aname
        set -l slug (string lower -- (string replace -ra "[^a-zA-Z0-9_-]" "-" -- "$aname"))
        if test -z "$slug"
            echo "❌ Cancelled: Key label required."
            exit 1
        end
        read -P "System Environment Variable Name (optional, e.g. OPENAI_API_KEY): " env_var
        read -P "Website / Provider URL (optional): " site_url
        read -P "Account Email (optional): " acct_email
        read -s -P "Paste API Secret Value (hidden): " asecret
        echo ""
        if test -z "$asecret"
            echo "❌ Cancelled: Empty secret."
            exit 1
        end
        set -l out_gpg "$su_root/vault/api/$slug.gpg"
        printf "%s" "$asecret" | gpg --symmetric --cipher-algo AES256 --batch --yes -o "$out_gpg"
        chmod 600 "$out_gpg"
        printf "ENV_VAR=%s
WEBSITE=%s
ACCOUNT=%s
" "$env_var" "$site_url" "$acct_email" > "$su_root/vault/api/$slug.meta"
        chmod 600 "$su_root/vault/api/$slug.meta"
        echo "✅ Encrypted and saved $slug -> $out_gpg (0600)"

    case view-api
        set -l afiles (ls -1 "$su_root/vault/api/"*.gpg 2>/dev/null)
        if test (count $afiles) -eq 0
            echo "No encrypted API keys stored yet."
            exit 0
        end
        echo "Available Encrypted API Keys:"
        for af in $afiles
            echo "  • "(basename "$af" .gpg)
        end
        echo ""
        read -P "Enter exact API key label to decrypt & view: " vname
        set -l target_gpg "$su_root/vault/api/$vname.gpg"
        if test -z "$vname" -o ! -f "$target_gpg"
            echo "❌ API key not found."
            exit 1
        end
        set -l meta_f "$su_root/vault/api/$vname.meta"
        if test -f "$meta_f"
            echo ""
            cat "$meta_f"
        end
        echo ""
        set_color --bold green
        echo "🔑 Decrypted Secret for [$vname]:"
        set_color normal
        gpg --decrypt --batch -q "$target_gpg"
        echo ""

    case export-api-env
        set -l afiles (ls -1 "$su_root/vault/api/"*.gpg 2>/dev/null)
        if test (count $afiles) -eq 0
            echo "No encrypted API keys stored yet."
            exit 0
        end
        set -l env_file "$su_root/vault/api-env.fish"
        echo "# Auto-generated by Command Center — source this in ~/.config/fish/config.fish" > "$env_file"
        chmod 600 "$env_file"
        set -l count_exp 0
        for af in $afiles
            set -l kname (basename "$af" .gpg)
            set -l meta_f "$su_root/vault/api/$kname.meta"
            if test -f "$meta_f"
                set -l ev (grep -E "^ENV_VAR=" "$meta_f" | string replace -r "^ENV_VAR=" "")
                if test -n "$ev"
                    echo "Decrypting $kname -> \$$ev..."
                    set -l sec (gpg --decrypt --batch -q "$af")
                    if test -n "$sec"
                        set -gx "$ev" "$sec"
                        printf "set -gx %s %s
" "$ev" (string escape -- "$sec") >> "$env_file"
                        set count_exp (math "$count_exp + 1")
                    end
                end
            end
        end
        echo "✅ Exported $count_exp API environment variable(s) to $env_file (chmod 600)."
        echo "Tip: Add 'test -f $env_file; and source $env_file' to ~/.config/fish/config.fish"

    case del-api
        set -l afiles (ls -1 "$su_root/vault/api/"*.gpg 2>/dev/null)
        if test (count $afiles) -eq 0
            echo "No encrypted API keys stored yet."
            exit 0
        end
        echo "Available Encrypted API Keys:"
        for af in $afiles
            echo "  • "(basename "$af" .gpg)
        end
        echo ""
        read -P "Enter exact API key label to move to .trash/: " dname
        set -l target_gpg "$su_root/vault/api/$dname.gpg"
        if test -z "$dname" -o ! -f "$target_gpg"
            echo "❌ API key not found."
            exit 1
        end
        read -P "⚠️  Remove encrypted API key [$dname] (recoverable from .trash/)? [y/N]: " cfm
        if contains -- (string lower -- (string trim -- "$cfm")) y yes
            set -l ts (date "+%Y%m%d_%H%M%S")
            mkdir -p "$su_root/.trash"
            mv "$target_gpg" "$su_root/.trash/{$ts}_{$dname}.gpg"
            test -f "$su_root/vault/api/$dname.meta"; and mv "$su_root/vault/api/$dname.meta" "$su_root/.trash/{$ts}_{$dname}.meta"
            echo "🗑️  Moved API key [$dname] to .trash/."
        else
            echo "Cancelled."
        end
end
