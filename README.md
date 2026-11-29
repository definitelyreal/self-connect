<!-- ai-suggestion:unverified | session:3944c96b-98ad-477a-b7b8-e0ca733778cb | date:2026-11-29 -->
# mac-screenshare-self-connect

Open a Screen Sharing window onto **another user account on the same Mac**, while you stay logged in to your own.

macOS won't let Screen Sharing connect to the Mac it is running on. This sets up a tiny relay: macOS listens on `127.0.0.1:5901` (reachable from this Mac only) and passes each connection to the Mac's own Screen Sharing. You connect to `127.0.0.1:5901` and sign in as the other account.

## Before you start

System Settings > General > Sharing > **Screen Sharing**: turn it on. Then, under its (i) button:

- set "Allow access for" to **Only these users**, and list only the accounts you need
- leave "Anyone may request permission to control screen" **off**
- leave "VNC viewers may control screen with password" **off**

(Screen Sharing lets other computers on your network ask to connect, protected by your account passwords. These settings keep that as tight as it can be.)

## Set it up

In Terminal, download the script:

```bash
curl -fsSLO https://raw.githubusercontent.com/mikemorgenstern/mac-screenshare-self-connect/main/screen-share-another-account-setup.sh
```

Then run it (it's short and commented, so read it first if you like):

```bash
bash screen-share-another-account-setup.sh
```

It checks that Screen Sharing is on, installs the relay, tests it, and opens the Screen Sharing sign-in box.

## Use it

1. In Screen Sharing, connect to `127.0.0.1:5901` (or run `open vnc://127.0.0.1:5901`).
2. Sign in with the **other** account's short name and password.
3. Choose the option to connect to a **virtual display** (the wording varies by macOS version).

You get that account's own desktop in a window, and your session stays as it is. Signing in as yourself shows your own screen inside itself; that's expected.

## Remove it

```bash
bash screen-share-another-account-setup.sh --uninstall
```

## What it changes

- One login item: `~/Library/LaunchAgents/local.screenshare-self-relay.plist`. Nothing runs until you connect, and it listens on `127.0.0.1` only.
- macOS shows a "Background Items Added" notice, and the item appears in System Settings > General > Login Items as **nc**. Leave it on; turning it off stops the relay.
- Nothing else: no SSH, no Remote Login, no passwords stored, no system settings changed.

## Prefer an AI assistant?

Paste [`prompt-for-an-ai-assistant.txt`](prompt-for-an-ai-assistant.txt) into Claude Code (or another assistant that can run commands on your Mac). It describes the same setup with the same limits.

## Notes

- Port 5901 taken? Use another: `PORT=5911 bash screen-share-another-account-setup.sh`, then connect to `127.0.0.1:5911`.
- Tested on macOS 27. The relay uses launchd's inetd-style sockets, which Apple's documentation discourages for new projects. If a future macOS drops them, an SSH tunnel (`ssh -N -L 5901:127.0.0.1:5900 localhost`, with Remote Login on) does the same job.
