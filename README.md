# keymouse

Move the mouse pointer, click and scroll with the keyboard on macOS.

I made it for permission prompts such as "Ghostty would like to use Bluetooth". You can only answer those with the mouse.

## Keys

Press your shortcut to turn keymouse on, and press it again to turn it off. An orange ring appears around the pointer while it's on.

| Key | Action |
| --- | --- |
| `h` `j` `k` `l` or arrow keys | Move the pointer. It speeds up the longer you hold the key |
| Shift + a move key | Scroll. It speeds up the longer you hold the key |
| Hold `s` | Move or scroll slowly |
| Space or Return | Click. Hold it down and move to drag |
| Command, Shift, Option or Control + Return | Click with that key held, e.g. Command-click to open a link in a new tab |
| Esc | Turn keymouse off |

While it's on, keymouse keeps plain key presses from reaching other apps. Key presses with Command, Option or Control still go through, except Return, so your other shortcuts keep working. Other apps don't see you press Shift, so they treat Shift + `j` as a plain scroll.

## Install

You need the Xcode Command Line Tools for `swiftc`. Install them with `xcode-select --install`.

```shell
git clone https://github.com/malone-c/keymouse.git
cd keymouse
swiftc -O keymouse.swift -o ~/.local/bin/keymouse
```

Tested on macOS 26.4.

## Start it with a shortcut

keymouse has no shortcut of its own. Start it from any tool that runs a command on a global shortcut. Running keymouse while it's already on turns it off, so one shortcut does both. In [AeroSpace](https://github.com/nikitabobko/AeroSpace), add a binding to `~/.aerospace.toml`:

```toml
[mode.main.binding]
alt-shift-m = 'exec-and-forget ~/.local/bin/keymouse'
```

## Permissions

keymouse needs Accessibility permission to read keys and send clicks. On macOS, a program uses the permissions of the app that started it. If your shortcut tool already has Accessibility permission, as AeroSpace does, keymouse needs nothing more. Otherwise, add the app that starts keymouse in System Settings → Privacy & Security → Accessibility.

Without the permission, keymouse prints `keymouse: no Accessibility permission for this process` and exits.

## Why permission prompts ignore the keyboard

A background system process, `UserNotificationCenter`, shows the prompts. Its windows never get keyboard focus, so your key presses go to the app you were using. The prompts also have no default button, so Return and Esc do nothing even when a prompt does have focus.

A program can't fix this by bringing the prompt to the front, because macOS ignores that request from background programs. Clicks sent by a program with Accessibility permission do work on the prompts. keymouse sends those clicks.
