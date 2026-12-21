# QuietBadge

<img src="Resources/QuietBadge.png" width="128" alt="QuietBadge icon: a menu bar with a hidden status badge">

Remove the annoying **System & App Protection Override** Live Activity badge from the macOS menu bar. QuietBadge targets the small icon macOS can leave behind even after the blue Live Activity pill is turned off. It leaves the pill setting, app permissions, and other menu bar items alone.

## Install

QuietBadge requires an Apple silicon Mac running macOS 27.3 or later.

**[Download QuietBadge.dmg](../../releases/latest/download/QuietBadge.dmg)**

1. Open the DMG and drag **QuietBadge** into **Applications**.
2. Open **QuietBadge** from Applications and click **Hide Badge Now**.
3. If prompted, click **Allow Access to Menu Bar Settings…** and select the Control Center preferences folder shown in the picker. macOS protects this folder, and QuietBadge needs access to hide the badge.
4. In version 1.2 or newer, turn on **Keep Badge Hidden in Background** to hide the badge again when macOS brings it back. If macOS asks, approve it in **System Settings → General → Login Items & Extensions**.

The download is signed and notarized. You don’t need Xcode, Terminal, or a signing identity.

The helper starts at login, runs even when the QuietBadge window is closed, and reapplies the hide setting on wake or when macOS shows the badge again. It adds no menu bar item. To stop it, open QuietBadge from Applications and turn off **Keep Badge Hidden in Background**.

QuietBadge watches only the relevant menu bar events and checks the badge preference periodically. It does not need Accessibility permission. The menu bar preferences are undocumented, so a system update could break this behavior.

To uninstall, stop the background helper, then move QuietBadge to the Trash. This does not restore the icon’s previous visibility setting.

If you installed an earlier version using the Terminal installer, move its `~/Library/LaunchAgents/local.menu-bar-visibility.plist` file to the Trash and sign out and back in before enabling the new login item.

## Build from source

```sh
bash build.sh
```

This produces a locally signed ZIP for development. Maintainers can use `bash build.sh --notarize` with `QUIETBADGE_SIGNING_IDENTITY` and `QUIETBADGE_NOTARY_PROFILE` to produce the signed and notarized DMG. Neither is needed by users.

To test the preference transformation without touching your menu bar:

```sh
mkdir -p .build
xcrun swiftc Sources/Visibility.swift Tests/verify.swift -o .build/verify
.build/verify
xcrun swiftc Sources/BadgeRecoveryGate.swift Tests/monitor.swift -o .build/verify-monitor
.build/verify-monitor
```
