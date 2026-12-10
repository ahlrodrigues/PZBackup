#!/bin/bash
# install.sh — PZ Backup installer. Checks the OS and installs the right version.
# Usage: bash install.sh

PKG="$(cd "$(dirname "$0")" && pwd)"
ok()   { printf '  \033[32m- %s\033[0m\n' "$1"; }
warn() { printf '  \033[33m! %s\033[0m\n' "$1"; }
fail() { printf '\n\033[31mERROR: %s\033[0m\n' "$1"; exit 1; }

WORKSHOP_ID=3821180981                   # PZ Backup on the Steam Workshop
APP_ID=108600                            # Project Zomboid on Steam

echo
echo "=== PZ Backup installer ==="
echo

# 1. Operating system
case "$(uname -s)" in
  Linux) ;;
  MINGW*|MSYS*|CYGWIN*)
    fail "You're on Windows. Close this terminal and double-click install.bat." ;;
  Darwin)
    fail "macOS is not supported yet." ;;
  *)
    fail "Unknown system: $(uname -s)" ;;
esac
ok "System: Linux"

# 2. Where the game keeps its saves (native Steam or Flatpak)
FLATPAK_HOME="$HOME/.var/app/com.valvesoftware.Steam"
BASE=""
for b in "$HOME/Zomboid" "$FLATPAK_HOME/Zomboid"; do
  if [ -d "$b/Saves" ] || [ -d "$b/saves" ]; then BASE="$b"; break; fi
done
if [ -z "$BASE" ]; then
  for b in "$HOME/Zomboid" "$FLATPAK_HOME/Zomboid"; do
    [ -d "$b" ] && { BASE="$b"; break; }
  done
fi
[ -z "$BASE" ] && fail "Zomboid folder not found. Start Project Zomboid once before installing."

KIND="native Steam"
case "$BASE" in "$FLATPAK_HOME"/*) KIND="Flatpak Steam" ;; esac
ok "Game folder: $BASE ($KIND)"

# Steam installations (native and Flatpak): where the Launch Options and the Workshop live
STEAM_ROOTS=""
for r in "$HOME/.local/share/Steam" "$HOME/.steam/steam" "$FLATPAK_HOME/.local/share/Steam"; do
  [ -d "$r" ] || continue
  real=$(readlink -f "$r")
  case " $STEAM_ROOTS " in *" $real "*) ;; *) STEAM_ROOTS="$STEAM_ROOTS $real" ;; esac
done

# Is the Steam client open? (Steam rewrites its config when it closes)
steam_aberta() {
  pgrep -f 'steam\.sh|ubuntu12_32/steam|steamrt64/steam|/app/bin/steam' >/dev/null 2>&1
}

# Is the PZ Backup Workshop item downloaded? Sets WS_DIR to its folder.
workshop_instalado() {
  local r lib pasta
  for r in $STEAM_ROOTS; do
    pasta="$r/steamapps/workshop/content/$APP_ID/$WORKSHOP_ID"
    [ -d "$pasta" ] && { WS_DIR="$pasta"; return 0; }
    [ -f "$r/steamapps/libraryfolders.vdf" ] || continue
    while IFS= read -r lib; do
      pasta="$lib/steamapps/workshop/content/$APP_ID/$WORKSHOP_ID"
      [ -d "$pasta" ] && { WS_DIR="$pasta"; return 0; }
    done < <(sed -n 's/.*"path"[[:space:]]*"\(.*\)".*/\1/p' "$r/steamapps/libraryfolders.vdf")
  done
  return 1
}

# 3. Mod
# The Workshop mod and a copy in Zomboid/mods share the same Mod ID and conflict,
# so when the Workshop item is installed the copy is not used (an old one is removed).
mkdir -p "$BASE/mods"
if workshop_instalado; then
  if grep -q '^id=PZBackupAHLR' "$BASE/mods/PZBackup/42/mod.info" 2>/dev/null; then
    rm -rf "$BASE/mods/PZBackup"
    ok "Removed the manual copy of the mod (the Workshop version is used instead)"
  fi
  ok "Mod: Workshop version found ($WS_DIR)"
  WS_VER=$(sed -n 's/^modversion=//p' "$WS_DIR/mods/PZBackup/42/mod.info" 2>/dev/null | tr -d '\r' | head -n1)
  SCRIPT_VER=$(sed -n 's/^VERSION="\([^"]*\)".*/\1/p' "$PKG/files/linux/pz-backup.sh" | head -n1)
  if [ -n "$WS_VER" ] && [ -n "$SCRIPT_VER" ] && [ "$WS_VER" != "$SCRIPT_VER" ]; then
    warn "Workshop mod is $WS_VER and the script is $SCRIPT_VER: update the mod in Steam (Workshop)"
  fi
else
  rm -rf "$BASE/mods/PZBackup"
  cp -r "$PKG/files/mod/PZBackup" "$BASE/mods/PZBackup"
  rm -f "$BASE/mods/PZBackup/common/.gitkeep"
  mkdir -p "$BASE/mods/PZBackup/common"
  ok "Mod installed in $BASE/mods/PZBackup"
  warn "Workshop item not found. Subscribe to it in Steam and run install.sh again to use the Workshop version"
fi

# 4. Script
install -m 755 "$PKG/files/linux/pz-backup.sh" "$BASE/pz-backup.sh"
ok "Script installed in $BASE/pz-backup.sh"

# 5. Optional dependencies
command -v python3 >/dev/null || warn "python3 not found: no beeps and no extra players.db death check (the mod still detects deaths)"
command -v rsync >/dev/null || warn "rsync not found: backups will be full copies instead of incremental (install rsync to save disk space)"
command -v paplay >/dev/null || command -v pw-play >/dev/null || command -v aplay >/dev/null \
  || warn "No audio player found (paplay/pw-play/aplay): no beeps"

# 6. Steam Launch Options (the script must start together with the game)
OPCAO="$BASE/pz-backup.sh game %command%"
LAUNCH_OK=0
echo
if [ -z "$STEAM_ROOTS" ]; then
  warn "Steam folder not found: set the Launch Option by hand (see below)"
elif steam_aberta; then
  # Steam is open: only check the file, never write to it
  for r in $STEAM_ROOTS; do
    for vdf in "$r"/userdata/*/config/localconfig.vdf; do
      [ -f "$vdf" ] || continue
      python3 "$PKG/files/linux/steam_launch.py" "$vdf" "$APP_ID" "$OPCAO" --so-verificar >/dev/null 2>&1
      rc=$?
      if [ "$rc" -eq 3 ]; then LAUNCH_OK=1; fi
    done
  done
  if [ "$LAUNCH_OK" -eq 1 ]; then
    ok "Steam Launch Option already set (Steam is open, nothing changed)"
  else
    warn "Steam is OPEN, so the Launch Option was NOT set (Steam would overwrite it)."
    echo "     >>> Close Steam and run:  bash install.sh   <<<"
    echo "     (the Launch Option is then set automatically)"
  fi
elif ! command -v python3 >/dev/null; then
  warn "python3 not found: cannot set the Launch Option automatically (set it by hand, see below)"
else
  for r in $STEAM_ROOTS; do
    for vdf in "$r"/userdata/*/config/localconfig.vdf; do
      [ -f "$vdf" ] || continue
      python3 "$PKG/files/linux/steam_launch.py" "$vdf" "$APP_ID" "$OPCAO"
      rc=$?
      if [ "$rc" -eq 0 ] || [ "$rc" -eq 3 ]; then LAUNCH_OK=1; fi
    done
  done
  if [ "$LAUNCH_OK" -eq 1 ]; then
    ok "Steam Launch Option ready: $OPCAO"
  else
    warn "Could not set the Launch Option automatically (see messages above)"
  fi
fi

# 7. What's left to do
if [ "$LAUNCH_OK" -eq 1 ]; then
  cat <<EOF

=== Done! ===

Play through Steam as usual: the script starts with the game and stops when it closes.
EOF
else
  cat <<EOF

=== Done, one manual step ===

Steam > right-click Project Zomboid > Properties > General >
   Launch Options. Paste this into the text field:

   $OPCAO
EOF
fi

cat <<EOF

In game: main menu > Mods > enable "PZ Backup" (also in your save's mod list).
In game: F8 = backup now, F9 = restore window (with a View log button).
When you die, the latest backup is restored by itself (turn off in Options > Mods).
To restore from the terminal (with the game CLOSED):
   $BASE/pz-backup.sh list
   $BASE/pz-backup.sh restore N

EOF
