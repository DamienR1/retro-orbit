#!/usr/bin/env bash
# Retro Orbit — connect the Proxmox desktop widget to a node (retro-orbit proxmox).
# Turns the widget on, then asks for the node and sets up ssh key login (the widget reads the
# cluster with `ssh <user@host> pvesh …`). With Claude Code or Hermes installed it offers to let the agent do it.
#   proxmox-connect.sh          → in a terminal window: connect (or show that it already works)
#   proxmox-connect.sh test     → is the widget connected? (exit 0 = yes)
set -uo pipefail

RD="${RETRO_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/retro-orbit}"
HOSTF="$RD/proxmox.host"
SSHO=(-o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=accept-new)

works() { [ -n "${1:-}" ] && ssh "${SSHO[@]}" "$1" 'pvesh get /version --output-format json' >/dev/null 2>&1; }

if [ "${1:-}" = test ]; then works "$(cat "$HOSTF" 2>/dev/null)"; exit; fi

# not in a terminal (menu, keybind): open one
if [ ! -t 0 ]; then
  exec setsid -f kitty --class retro-orbit-term --title "Retro Orbit: connect Proxmox" bash -c \
    "'$0'; echo; read -rsn1 -p 'Press a key to close'" >/dev/null 2>&1
fi

say() { printf '\033[1;33m::\033[0m %s\n' "$*"; }

# 1. widget on, Proxmox card shown
"$RD/retro-theme.sh" --widgets on >/dev/null 2>&1 || true
if grep -qx proxmox "$RD/widgets-hidden" 2>/dev/null; then
  grep -vx proxmox "$RD/widgets-hidden" > "$RD/widgets-hidden.tmp"; cat "$RD/widgets-hidden.tmp" > "$RD/widgets-hidden"; rm -f "$RD/widgets-hidden.tmp"   # in place: keeps the widgets' file watch
fi
say "Desktop widgets are on, with the Proxmox card."

old="$(cat "$HOSTF" 2>/dev/null)"
if works "$old"; then say "Already connected to $old. The card fills in within 30 s."; exit 0; fi

# 2. an AI agent can do the rest
TASK="Connect the Retro Orbit Proxmox desktop widget. Ask me for the Proxmox node's address and ssh user (usually root). \
Make sure ~/.ssh has a key (ssh-keygen -t ed25519 if not), then run ssh-copy-id for that user@host in a terminal so I can type the Proxmox password myself; never ask me for the password. \
Check that 'ssh -o BatchMode=yes user@host pvesh get /version' works, then write user@host as the only line of $HOSTF. \
Finish by running: python3 $RD/widgets/data.py proxmox"
agent=""; command -v claude >/dev/null 2>&1 && agent=claude; [ -z "$agent" ] && command -v hermes >/dev/null 2>&1 && agent=hermes
if [ -n "$agent" ]; then
  read -rp "$(say "Let ${agent^} set it up for you? [y/N] ")" a
  if [[ "$a" =~ ^[yY] ]]; then
    case "$agent" in
      claude) exec claude "$TASK" ;;
      hermes) exec hermes chat -q "$TASK" ;;
    esac
  fi
fi

# 3. by hand
say "The widget reads your cluster over ssh from one node (any node of a cluster works)."
read -rp "Node address (IP or name, like 192.168.1.201): " host
host="${host// /}"; [ -n "$host" ] || { echo "No address: nothing changed."; exit 1; }
read -rp "ssh user [root]: " user; user="${user:-root}"
target="$user@$host"

if ! works "$target"; then
  [ -f "$HOME/.ssh/id_ed25519" ] || [ -f "$HOME/.ssh/id_rsa" ] || { say "Making an ssh key (no passphrase)…"; ssh-keygen -q -t ed25519 -N "" -f "$HOME/.ssh/id_ed25519"; }
  say "Copying your key to $target: type that account's Proxmox password when asked (once)."
  ssh-copy-id -o StrictHostKeyChecking=accept-new "$target" || { echo "Couldn't copy the key. Check the address and password, then run: retro-orbit proxmox"; exit 1; }
fi
if ! works "$target"; then
  echo "ssh works, but 'pvesh' didn't answer on $target. Is it a Proxmox node, and does $user have access? (root does)"; exit 1
fi
echo "$target" > "$HOSTF"
say "Connected to $target. The card fills in within 30 s."
python3 "$RD/widgets/data.py" proxmox 2>/dev/null | head -c 300; echo
notify-send -a "Retro Orbit" "Proxmox widget connected" "$target" 2>/dev/null || true
