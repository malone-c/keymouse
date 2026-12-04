# keymouse

Move the mouse pointer and click with the keyboard on macOS.

I made it for permission prompts such as "Ghostty would like to use Bluetooth". You can only answer those with the mouse.

## Keys

Start keymouse with a shortcut. An orange ring appears around the pointer while it runs.

| Key | Action |
| --- | --- |
| `h` `j` `k` `l` or arrow keys | Move the pointer. It speeds up the longer you hold the key |
| Shift + a move key | Move slowly |
| Space or Return | Click and quit |
| Esc | Quit without clicking |

While it runs, keymouse takes every key you press, so nothing you type reaches other apps. It quits by itself after 30 seconds without a key press.

## Install

You need the Xcode Command Line Tools for `swiftc`. Install them with `xcode-select --install`.

```shell
git clone https://github.com/malone-c/keymouse.git
cd keymouse
swiftc -O keymouse.swift -o ~/.local/bin/keymouse
```

Tested on macOS 26.4.

## Start it with a shortcut

keymouse has no shortcut of its own. Start it from any tool that runs a command on a global shortcut. In [AeroSpace](https://github.com/nikitabobko/AeroSpace), add a binding to `~/.aerospace.toml`:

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
