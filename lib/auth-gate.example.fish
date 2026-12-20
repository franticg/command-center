#!/usr/bin/env fish
# ==============================================================================
#  Optional Hardware Smart Card / YubiKey + PIN Gate Example
#  To enable:
#    1. Copy this file to lib/auth-gate.fish and chmod +x lib/auth-gate.fish
#    2. Set AUTH_HOOK: "$HOMEDIR/lib/auth-gate.fish" in config.yaml
#    3. Add AUTH=sc-pin to any .init or .item header you want protected
# ==============================================================================

set -l action_label "$argv[1]"
if test -z "$action_label"
    set action_label "Privileged Command Center Action"
end

set_color --bold bryellow
echo "🔐 Smart Card + PIN Security Challenge Required"
set_color normal
echo "  • Target Action : $action_label"
echo ""

set -l card_present 0
if type -q pkcs11-tool; and pkcs11-tool --list-slots 2>/dev/null | grep -qiE "token label|YubiKey|PIV"
    set card_present 1
else if type -q ykman; and ykman list 2>/dev/null | grep -qi "YubiKey"
    set card_present 1
else if type -q gpg; and gpg --card-status >/dev/null 2>&1
    set card_present 1
end

if test $card_present -eq 0
    set_color --bold brred
    echo "❌ DENIED: No Smart Card / Security Key detected. Insert your key and retry."
    set_color normal
    exit 1
end

sudo -k
if sudo -v
    set_color --bold green
    echo "✅ Authorized ($action_label)"
    set_color normal
    exit 0
else
    set_color --bold brred
    echo "❌ DENIED: PIN / password verification failed."
    set_color normal
    exit 1
end
