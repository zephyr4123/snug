# Known Limitations

[简体中文](limitations.md) · **English** · [日本語](limitations.ja.md)

Snug's known limitations and their workarounds, listed as general and per remote desktop app. Technical background for each: [How It Works](../architecture/how-it-works.md#已知限制的技术原因) (in Chinese).

## General

| Limitation | Details |
| :--- | :--- |
| Relies on undocumented macOS APIs | May break after a major macOS update |
| Not an official product | Unaffiliated with UU Remote, CrossDesk, AskLink, RustDesk, ToDesk, or their developers; their updates may affect some features |
| No automatic portrait–landscape rotation | One screen per orientation, switched in the remote desktop app when rotating |
| Each screen fits one remote app | Proportions follow the app chosen in 「适配远控」 (Fit remote) in the screen's details; connecting with another app leaves bars. If you switch apps often, add a screen for each |
| Phones taller than 2:1 keep thin bars in portrait | Portrait proportions are capped at 2:1; the excess shows as bars at the top and bottom |
| In desktop mode, system Open and Save panels may extend beyond the screen | The panel is at least about 880 points wide, wider than a phone's portrait screen; desktop mode doesn't switch resolutions automatically, so when the panel appears on a window, its buttons on the right fall off screen. Choose a resolution of 900 points or wider for this screen in System Settings › Displays; in touch mode, Snug switches automatically |
| No return to the original screen on a Mac without a display | macOS provides a default screen only when no display is connected, and removes it once a Snug screen appears; exit the screen from 「屏幕设置」 (Screen Settings) on the screen, or switch it off in Settings, to restore the original picture |
| Force-quitting Snug with the lid closed may leave the Mac's own screen off | During a lid-closed session, macOS turns off the Mac's own screen when a Snug screen is removed, the Mac is locked, or the display sleeps when idle, and Snug turns it back on; if Snug is force-quit, crashes, or quits while the display is asleep, open the lid to restore it |
| A Snug screen may occasionally remain after a session | Occurs when the system log misses the end of the stream, with the menu bar still showing the session as active (「远程中」); switch off the active screens in Settings to restore |
| VS Code and Cursor may keep the enlarged text size after a window is closed on the mobile device with a shortcut or menu | If the text appears too large after the session, press ⌘- to restore it (the number of steps is shown on screen at closing); unaffected when closing via the window's close button or from the App Library |

## UU Remote

| Limitation | Details |
| :--- | :--- |
| Only one controlling device at a time | Screens used in turn; simultaneous sessions from several devices not supported |
| Every connection starts on the main display | One manual selection in the screen list; with Set as main display, every connection lands on that screen |
| At most 5 screens listed on a Mac | The Mac's own displays included; when controlling from a Mac, switch off unused Snug screens first |

## CrossDesk

| Limitation | Details |
| :--- | :--- |
| CrossDesk 1.7.8 or later required on the Mac | Version 1.7.7 and earlier detect displays only at launch, so Snug's screens show up only after restarting CrossDesk; Snug no longer handles older versions separately |
| Displays detected only when connecting | With 「提前准备虚拟屏」 on, the screen can be chosen right on connection. Without it, Snug creates its screen after the connection is made, so this connection's display menu leaves it out, and the menu bar shows 「重新连接 CrossDesk 以识别新屏幕」 (reconnect CrossDesk to detect new screens); reconnect within 15 seconds of disconnecting to choose it |
| Absolute Mouse required, with the virtual mouse hidden | In Relative mouse mode, a one-finger drag only moves the pointer, and Snug does not translate it. From 1.7.8, a virtual mouse appears by default on every connection; while it shows, taps land at its arrow tip, not under the finger, so tap Hide mouse in the floating menu |
| No drag-selecting text on Android | After a hold of about 0.4 seconds (the Android default long-press timeout, adjustable in Accessibility settings), the phone app treats it as a long-press and sends a right-click; the drag that follows is not sent to the Mac, so Snug has nothing to convert. To select text, double-tap a word, or use Copy or Select All in the context menu |

More details: [CrossDesk adapter](../remotes/crossdesk/README.md) (in Chinese).

## AskLink

| Limitation | Details |
| :--- | :--- |
| Every connection starts on the main display | Switch displays in the control panel and choose the last one (the list shows no screen names); with Set as main display, every connection lands on that screen |
| Displays detected only when connecting | With 「提前准备虚拟屏」 on, the screen can be chosen right on connection. Without it, Snug creates its screen after the connection is made, so this connection's display list leaves it out, and the menu bar shows 「重新连接 连连控 以识别新屏幕」 (reconnect AskLink to detect new screens); reconnect within 15 seconds of disconnecting to choose it |
| No one-finger drag sent to the Mac | The phone app handles a one-finger drag locally to pan its view, so the Mac receives no events (verified on a real phone) and Snug has nothing to convert. Scroll by holding for about half a second, then dragging, which follows the finger and keeps momentum the same way; hold for about 1 second to right-click; drag-selecting text is unavailable |
| The picture freezes after exiting the screen in view | Switch displays in the control panel |

More details: [AskLink adapter](../remotes/asklink/README.md) (in Chinese).

## RustDesk

| Limitation | Details |
| :--- | :--- |
| Self-hosted servers only | The official public servers are overseas and hard to reach from mainland China, so they are out of scope; enter your self-hosted ID server and Key on both ends; see [Self-hosted server](../remotes/rustdesk/self-hosted.md) (in Chinese) |
| Every connection starts on the main display | Switch displays in the display menu and choose the last one (the menu shows only numbers); with Set as main display, every connection lands on that screen |
| Touch mode required | In Mouse mode a one-finger drag moves the cursor as usual, but double-tap, then drag becomes scrolling; Snug cannot tell which mode the phone uses |
| No text selection by dragging | After about half a second of holding, the phone app treats it as a long-press and sends a right-click, then stops sending the drag, so Snug has nothing to convert. Without Snug, a one-finger drag selects text; Snug turns it into scrolling. To select text, double-tap a word, use Copy or Select All in the long-press context menu, press Shift with the arrow keys, or turn off Snug's 「触控手势」 (Touch gestures) and use RustDesk's own drag selection |
| A small jump when a swipe starts | RustDesk sends a swipe only after the finger has moved a short distance, then catches up at once; Snug follows it as is, so the first step jumps slightly |

More details: [RustDesk adapter](../remotes/rustdesk/README.md) (in Chinese).

## ToDesk

| Limitation | Details |
| :--- | :--- |
| Every connection starts on the main display | Switch displays under 「屏幕」 (Screen) in the toolbar and choose the last one (the menu shows only numbers); with Set as main display, every connection lands on that screen |
| No one-finger drag sent to the Mac | The phone app handles a one-finger drag locally to pan its view, so the Mac receives no events (verified on a real phone) and Snug has nothing to convert. Scroll by holding for about half a second, then dragging, which follows the finger and keeps momentum the same way; drag-selecting text is unavailable |
| A long-press is not a right-click | On iPhone a long-press sends nothing; on Android it is a click. Tap with two fingers to right-click |

More details: [ToDesk adapter](../remotes/todesk/README.md) (in Chinese).
