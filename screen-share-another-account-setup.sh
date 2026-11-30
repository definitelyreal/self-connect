#!/bin/bash
# Screen Share Another Account: one-time setup for a Mac.
#
# Lets you open a Screen Sharing window onto a DIFFERENT user account on the
# same Mac you are using, while you stay logged in to your own. macOS refuses
# to screen-share to its own address, so this adds a tiny relay: macOS itself
# listens on 127.0.0.1:5901 and passes each connection to this Mac's own
# Screen Sharing (port 5900). You connect Screen Sharing to 127.0.0.1:5901.
#
# What it changes:
#  - One login item: ~/Library/LaunchAgents/local.screenshare-self-relay.plist
#    Nothing runs until you connect. It listens on 127.0.0.1 only, so it opens
#    nothing to the network. No SSH, no keys, no passwords stored.
#  - macOS shows a "Background Items Added" notice, and the item appears in
#    System Settings > General > Login Items as "nc". Leave it on; turning it
#    off stops the relay.
#
# Before you run it: System Settings > General > Sharing > Screen Sharing: turn it on.
#  Note: Screen Sharing itself lets other computers on the same network ask to
#  connect, protected by your account passwords. Under its (i) button, set
#  "Allow access for" to "Only these users" and list only the accounts you need,
#  and leave "Anyone may request permission to control screen" and
#  "VNC viewers may control screen with password" turned off.
#
# Run it:     bash screen-share-another-account-setup.sh
# Remove it:  bash screen-share-another-account-setup.sh --uninstall
# Other port: PORT=5911 bash screen-share-another-account-setup.sh

set -u

PORT="${PORT:-5901}"
LABEL="${LABEL:-local.screenshare-self-relay}"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
UIDN="$(id -u)"

say()  { printf '%s\n' "$*"; }
fail() { say ""; say "Stopped: $1"; [ -n "${2:-}" ] && say "What to do: $2"; exit 1; }
can_connect()  { nc -z -G 2 127.0.0.1 "$1" >/dev/null 2>&1; }
agent_loaded() { launchctl print "gui/$UIDN/$LABEL" >/dev/null 2>&1; }

unload() {
  agent_loaded || return 0
  launchctl bootout "gui/$UIDN/$LABEL" 2>/dev/null
  for i in 1 2 3 4 5 6 7 8 9 10; do agent_loaded || return 0; sleep 0.5; done
}

LOGIN_ITEMS_HINT="If you turned off \"nc\" in System Settings > General > Login Items, turn it back on."

case "$PORT" in
  ''|*[!0-9]*) fail "PORT must be a number, for example 5911." ;;
esac
{ [ "$PORT" -ge 1024 ] && [ "$PORT" -le 65535 ] && [ "$PORT" != 5900 ]; } || \
  fail "PORT must be between 1024 and 65535 (and not 5900)." "For example: PORT=5911 bash $0"
[ "$(uname)" = "Darwin" ] || fail "This is for macOS only."

case "${1:-}" in
  --uninstall)
    if agent_loaded || [ -f "$PLIST" ]; then
      unload; rm -f "$PLIST"
      say "Removed the relay and its login item."
      say "Screen Sharing settings were left as they were."
    else
      say "Nothing to remove: the relay is not installed."
    fi
    exit 0 ;;
  ""|--no-open) ;;
  *) fail "Unknown option: $1" "Run it with no option, or with --uninstall." ;;
esac

say "Checking that Screen Sharing is on..."
can_connect 5900 || fail "Screen Sharing is off." \
  "System Settings > General > Sharing: turn on Screen Sharing, then run this again."

say "Installing the relay..."
mkdir -p "$HOME/Library/LaunchAgents"
unload   # an earlier install of this relay frees its port here
if can_connect "$PORT"; then
  rm -f "$PLIST"
  fail "Something else is already using port $PORT on this Mac." \
    "Pick another port, for example: PORT=5911 bash $0"
fi
cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key>
  <array>
    <string>/usr/bin/nc</string>
    <string>127.0.0.1</string>
    <string>5900</string>
  </array>
  <key>inetdCompatibility</key>
  <dict><key>Wait</key><false/></dict>
  <key>Sockets</key>
  <dict>
    <key>Listener</key>
    <dict>
      <key>SockNodeName</key><string>127.0.0.1</string>
      <key>SockServiceName</key><string>$PORT</string>
      <key>SockType</key><string>stream</string>
      <key>SockFamily</key><string>IPv4</string>
    </dict>
  </dict>
</dict>
</plist>
EOF
plutil -lint "$PLIST" >/dev/null || fail "The login item file came out malformed: $PLIST"
if ! launchctl bootstrap "gui/$UIDN" "$PLIST" 2>/dev/null; then
  sleep 2
  launchctl bootstrap "gui/$UIDN" "$PLIST" || fail "macOS would not load the relay." \
    "$LOGIN_ITEMS_HINT Otherwise log out and back in (it loads at login), then run this again."
fi

say "Testing the relay..."
banner=""
for i in 1 2 3 4 5; do
  banner="$( (exec 3<>"/dev/tcp/127.0.0.1/$PORT" && read -r -t 5 -n 12 b <&3 && printf '%s' "$b") 2>/dev/null )"
  case "$banner" in RFB*) break ;; esac
  sleep 1
done
case "$banner" in
  RFB*) ;;
  *) fail "The relay did not answer." \
       "$LOGIN_ITEMS_HINT Also check that Screen Sharing is still on, then run this again." ;;
esac

say ""
say "Done. The relay is ready and comes back by itself at every login."
say ""
say "To reach another account:"
say "  1. Open Screen Sharing and connect to 127.0.0.1:$PORT (or run: open vnc://127.0.0.1:$PORT)."
say "  2. Sign in with the OTHER account's short name and password."
say "  3. When asked how to connect, choose \"Log in as yourself\" (meaning the account you just typed)."
say "     You get that account's own desktop in a window; your session stays as it is."
say "  (Signing in with the account you are already using shows your own screen inside itself. That is expected.)"
say ""
say "macOS may show a \"Background Items Added\" notice for \"nc\". That is this relay; leave it on."
say "To remove it later: bash $0 --uninstall"

[ "${1:-}" = "--no-open" ] || open "vnc://127.0.0.1:$PORT"
