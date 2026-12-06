# keymouse

Move the mouse pointer, click and scroll with the keyboard on macOS.

I made it for permission prompts such as "Ghostty would like to use Bluetooth". You can only answer those with the mouse.

## Keys

keymouse runs in the background. Press Control + Option + M to turn it on, and press it again to turn it off. An orange ring appears around the pointer while it's on.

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
mkdir -p ~/.local/bin
swiftc -O keymouse.swift -o ~/.local/bin/keymouse
```

Then make it start when you log in, turned off, and start it now:

```shell
mkdir -p ~/Library/LaunchAgents
cat > ~/Library/LaunchAgents/io.github.malone-c.keymouse.plist <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>io.github.malone-c.keymouse</string>
    <key>ProgramArguments</key>
    <array>
        <string>$HOME/.local/bin/keymouse</string>
        <string>--background</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <dict>
        <key>SuccessfulExit</key>
        <false/>
    </dict>
</dict>
</plist>
EOF
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/io.github.malone-c.keymouse.plist
```

To stop it and keep it from starting at login:

```shell
launchctl bootout gui/$(id -u)/io.github.malone-c.keymouse
rm ~/Library/LaunchAgents/io.github.malone-c.keymouse.plist
```

Tested on macOS 26.4.

## Permissions

keymouse needs Accessibility permission to read keys and send clicks. The first time it starts, macOS asks you to give it that permission in System Settings → Privacy & Security → Accessibility. Turn keymouse on in that list, and it starts working.

If keymouse stops responding after you rebuild it, remove it from the Accessibility list and add it again. macOS gives the permission to one exact build.

## Use your own shortcut

Running `keymouse` while it's already running turns it on or off. So any tool that runs a command on a global shortcut can control it, and starts it if it isn't running yet. In [AeroSpace](https://github.com/nikitabobko/AeroSpace), add a binding to `~/.aerospace.toml`:

```toml
[mode.main.binding]
alt-shift-m = 'exec-and-forget ~/.local/bin/keymouse'
```

A program uses the permissions of the app that started it. If your shortcut tool already has Accessibility permission, as AeroSpace does, keymouse started this way needs no permission of its own.

To change the built-in shortcut instead, edit `toggleShortcutKeyCode` and `toggleShortcutModifiers` in `keymouse.swift` and rebuild.

## Why permission prompts ignore the keyboard

A background system process, `UserNotificationCenter`, shows the prompts. Its windows never get keyboard focus, so your key presses go to the app you were using. The prompts also have no default button, so Return and Esc do nothing even when a prompt does have focus.

A program can't fix this by bringing the prompt to the front, because macOS ignores that request from background programs. Clicks sent by a program with Accessibility permission do work on the prompts. keymouse sends those clicks.
