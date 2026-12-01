![Self Connect: screen share to another user account on the same Mac](docs/header.png)

# Self Connect

**It hasn't been possible to log into multiple accounts at the same time on a mac. Here's a workaround.**

MacOS lets you screen share to a remote computer as a user account that's not logged in and run most programs, but it doesn't allow this when you are sitting at the computer. Self Connect gets around that with a tiny relay: macOS listens on `127.0.0.1:5901` (reachable from this Mac only) and passes each connection to the Mac's own Screen Sharing. You connect to the relay and sign in as the other account.

This is a bit of AppleScript that sets it up for you. **[Download the release](https://github.com/mikemorgenstern/self-connect/releases/latest/download/Self-Connect.zip)** and load it in AppleScript to see what code is running.

One thing I'm using it for is keeping two Dropbox instances open at the same time to sync some folders to my local drive and some to my external. You could also use it to have agents run screen control on your secondary account.

Enjoy and please send PRs! Thanks to my pair programmer Claude for writing the whole thing.

## Before you start

System Settings > General > Sharing > **Screen Sharing**: turn it on. Then, under its (i) button:

- set "Allow access for" to **Only these users**, and list only the accounts you need
- leave "Anyone may request permission to control screen" **off**
- leave "VNC viewers may control screen with password" **off**

(Screen Sharing lets other computers on your network ask to connect, protected by your account passwords. These settings keep that as tight as it can be.)

## Option 1: the app

**Self Connect.app** is a small AppleScript app. Open it and Screen Sharing comes up at the sign-in box. Quit Screen Sharing and the relay stops and the app quits. Nothing is installed in the background, and nothing runs while the app is closed.

It isn't a black box: open it in Script Editor (or read [`app/Self Connect.applescript`](app/Self%20Connect.applescript)) to see every step. The relay's settings are in [`app/relay.plist`](app/relay.plist).

**Download it (easiest):** get **[Self-Connect.zip](https://github.com/mikemorgenstern/self-connect/releases/latest/download/Self-Connect.zip)** from the [latest release](https://github.com/mikemorgenstern/self-connect/releases/latest), open it, and drag **Self Connect** into Applications. It's signed with a Developer ID and notarized by Apple, so it opens without warnings.

**Or build it yourself** on your own Mac and put it in Applications, in Terminal:

```bash
cd ~/Downloads && curl -fsSL https://github.com/mikemorgenstern/self-connect/archive/refs/heads/main.zip -o self-connect.zip && unzip -oq self-connect.zip && bash self-connect-main/app/build-app.sh --install
```

Built on your own Mac, it also opens without warnings. To remove either one, drag it to the Trash.

## Option 2: an always-on relay (no app)

If you'd rather have `127.0.0.1:5901` work any time without opening an app, install the relay as a login item. Download the script:

```bash
curl -fsSLO https://raw.githubusercontent.com/mikemorgenstern/self-connect/main/screen-share-another-account-setup.sh
```

Then run it (it's short and commented, so read it first if you like):

```bash
bash screen-share-another-account-setup.sh
```

It checks that Screen Sharing is on, installs the relay, tests it, and opens the Screen Sharing sign-in box. To remove it:

```bash
bash screen-share-another-account-setup.sh --uninstall
```

What it changes: one login item, `~/Library/LaunchAgents/local.screenshare-self-relay.plist`. Nothing runs until you connect, and it listens on `127.0.0.1` only. macOS shows a "Background Items Added" notice and lists it in System Settings > General > Login Items as **nc**. Leave it on; turning it off stops the relay. Nothing else changes: no SSH, no Remote Login, no passwords stored, no system settings changed.

## Signing in

1. In the Screen Sharing sign-in box, use the **other** account's short name and password.
2. When Screen Sharing asks how to connect, choose **Log in as yourself**. ("Yourself" means the account whose name and password you just typed.)

You get that account's own desktop in a window, and your session stays as it is. (If you sign in with the account you're already using, you'll see your own screen inside itself; that's expected.)

## Prefer to have your AI set it up?

Paste [`prompt-for-an-ai-assistant.txt`](prompt-for-an-ai-assistant.txt) into Claude / Codex / etc. It describes the always-on relay with the same limits.

## Notes

- Port 5901 taken? The app picks the next free port by itself. For the script: `PORT=5911 bash screen-share-another-account-setup.sh`, then connect to `127.0.0.1:5911`.
- If something on this Mac already leads to Screen Sharing on one of those ports (an SSH tunnel you set up, or Option 2), the app uses it instead of starting its own relay.
- Tested on macOS 27. The relay uses launchd's inetd-style sockets, which Apple's documentation discourages for new projects. If a future macOS drops them, an SSH tunnel (`ssh -N -L 5901:127.0.0.1:5900 localhost`, with Remote Login on) does the same job.
