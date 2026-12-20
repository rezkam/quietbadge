# QuietBadge

<img src="Resources/QuietBadge.png" width="128" alt="QuietBadge icon: a menu bar with a hidden status badge">

Remove the annoying **System & App Protection Override** Live Activity badge from the macOS menu bar. QuietBadge targets the small icon macOS can leave behind even after the blue Live Activity pill is turned off. It leaves the pill setting, app permissions, and other menu bar items alone.

## Install

QuietBadge requires an Apple silicon Mac running macOS 27.3 or later.

1. Unzip the signed `QuietBadge.zip` and move `QuietBadge.app` to Applications.
2. Open QuietBadge and click **Hide Badge Now**.
3. Turn on **Hide again at login** if you want QuietBadge to reapply the setting. If macOS asks, approve it in **System Settings → General → Login Items & Extensions**.

Once a signed build is published, it will be available on the [Releases page](../../releases). You don’t need Xcode, Terminal, or a signing identity to use it. If QuietBadge cannot change the preference, it offers to request access to the Control Center preferences folder.

The login helper waits 15 seconds, reapplies the hide setting, and exits. It does not run continuously or restart on wake. These are undocumented macOS preferences, so a system update could break this behavior.

To uninstall, turn off **Hide again at login**, then move QuietBadge to the Trash. This does not restore the icon’s previous visibility setting.

If you installed an earlier version using the Terminal installer, move its `~/Library/LaunchAgents/local.menu-bar-visibility.plist` file to the Trash and sign out and back in before enabling the new login item.

## Build from source

```sh
bash build.sh
```

This produces a locally signed archive for development. Maintainers can use `bash build.sh --notarize` with `QUIETBADGE_SIGNING_IDENTITY` and `QUIETBADGE_NOTARY_PROFILE` to produce the signed and notarized archive. Neither is needed by users.

To test the preference transformation without touching your menu bar:

```sh
mkdir -p .build
xcrun swiftc Sources/Visibility.swift Tests/verify.swift -o .build/verify
.build/verify
```
