# QuietBadge repository instructions

- Deliver verified changes by pushing signed commits directly to `main`. Do not open pull requests for this repository.
- Build the distributable with `bash build.sh --notarize`. Verify the signed app and the signed, stapled DMG before uploading it to a GitHub release.
- Keep the installer steps in the README usable without Terminal, Xcode, or a signing identity.
