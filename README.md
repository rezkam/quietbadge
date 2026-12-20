# QuietBadge

Remove the annoying **System & App Protection Override** Live Activity badge from the macOS menu bar. QuietBadge targets the small icon macOS can leave behind even after the blue Live Activity pill is turned off. It leaves the pill setting, app permissions, and other menu bar items alone.

## Install

Requires macOS 27.3 or later in the 27.x series and Apple’s Command Line Tools. If `xcrun swiftc --version` fails, run `xcode-select --install` first.

Clone this repository, then run the installer from its root:

```sh
bash install.sh
```

This builds and locally signs `~/Applications/QuietBadge.app`, then installs a per-user LaunchAgent. No admin access or third-party dependencies. To sign with your own Developer ID certificate instead:

```sh
QUIETBADGE_SIGNING_IDENTITY='<Developer ID Application identity>' bash install.sh
```

Sign out and back in. QuietBadge waits 15 seconds for the menu bar, reapplies the hide setting, and exits. It does not run continuously or start again when the Mac wakes. If macOS restores the icon after wake, it will be hidden again at the next login.

## Uninstall

In Finder, move `~/Applications/QuietBadge.app` and `~/Library/LaunchAgents/local.menu-bar-visibility.plist` to the Trash. This stops future runs but does not restore the icon’s previous visibility setting.

## How it works

QuietBadge updates only the visibility preferences for Apple’s Protection Override status item. It performs an on/off transition so the running menu bar picks up the change. These are undocumented preferences, so a macOS update could break this behavior. The [Disbar project](https://github.com/stuible/disbar) documents the same macOS preference.

To test the preference transformation without touching your menu bar:

```sh
mkdir -p .build
xcrun swiftc Sources/Visibility.swift Tests/verify.swift -o .build/verify
.build/verify
```
