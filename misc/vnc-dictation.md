# VNCDictation

Makes [FreeFlow](https://github.com/zachlatta/freeflow) dictation work inside a
macOS Screen Sharing (VNC) window. Dictate on the laptop, and the text lands on
the Mac you're controlling.

## Why it's needed

FreeFlow inserts text by pasting: it puts the transcript on the clipboard, sends
a synthetic Cmd+V, then restores the old clipboard. Over VNC that fails twice:

- Screen Sharing forwards only the `v`. The Command flag on a synthetic event
  isn't a real key press, so it's dropped.
- The clipboard is restored before it can sync to the remote Mac.

## How it works

FreeFlow logs every transcript, with the app that was frontmost, to
`~/Library/Application Support/FreeFlow/PipelineHistory.sqlite`.

VNCDictation is a small background app that polls that history every 0.3 s.
When a new transcript was dictated into Screen Sharing, it presses Delete (to
erase the stray `v`) and types the text as real keystrokes, which Screen Sharing
forwards.

It never touches the clipboard, and FreeFlow is not modified.

It's an app rather than a script because Accessibility permission (needed to
send keystrokes) is granted per app. Granting it to `osascript` would let any
script on the machine type anywhere. This way only this code can.

## Files

- `vnc-dictation.applescript` is the source. It's the whole program.
- `build-vnc-dictation.sh` compiles it to `~/Applications/VNCDictation.app` (a
  stay-open applet, no Dock icon, ad hoc signed).

## Setting it up on a new Mac

Do this on the machine you dictate **from**, with FreeFlow installed. About 3
minutes.

1. Build and start it:
   ```bash
   ~/.dotfiles/misc/build-vnc-dictation.sh && open ~/Applications/VNCDictation.app
   ```
2. System Settings → Privacy & Security → Accessibility → **+**, press
   Cmd+Shift+G, enter `~/Applications/VNCDictation.app`, then turn it on.
3. Dictate into a Screen Sharing window once. When macOS asks whether
   VNCDictation may control "System Events", click OK.
4. Start it at login:
   ```bash
   osascript -e 'tell application "System Events" to make login item at end with properties {path:"'"$HOME"'/Applications/VNCDictation.app", hidden:true}'
   ```

Rebuilding changes the app's signature, so step 2 has to be redone after every
rebuild.

## Limits

- Text is typed through the local keyboard layout (Danish). A character that
  layout can't type is dropped, and the remote Mac must use the same layout.
- Long texts arrive at typing speed, not paste speed.
- It depends on FreeFlow's history database. If a FreeFlow update renames the
  table or columns, it stops working. Errors are written to
  `/tmp/vnc-dictation.err`.
