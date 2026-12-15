# Release

This fork is built and installed on one Mac; there are no published releases, no CI and no in-app
updater. To move forward, pull or edit the source and rebuild. The development loop is in
[development.md](development.md); the signing identity is in [signing.md](signing.md).

## Installing a build

```sh
xcodebuild -project Tinycast.xcodeproj -scheme Tinycast -configuration Release \
    -derivedDataPath build/DerivedData build
osascript -e 'quit app "Tinycast"'
ditto build/DerivedData/Build/Products/Release/Tinycast.app /Applications/Tinycast.app
open /Applications/Tinycast.app
```

`project.yml` already signs with `Tinycast Self-Signed`, so every rebuild keeps the Accessibility
grant. Pass `MARKETING_VERSION=x.y.z` to label a build; nothing reads it but About.

## Packaging a DMG

```sh
./Scripts/build-dmg.sh            # -> build/Tinycast-<version>.dmg (version from project.yml)
./Scripts/build-dmg.sh 0.5.7      # -> build/Tinycast-0.5.7.dmg
```

It builds a Release `Tinycast.app` signed with `Tinycast Self-Signed` and packs it with
`Scripts/make-dmg.sh`. The DMG opens as a styled install window: `make-dmg.sh` mounts a writable
image, and `Scripts/dmg-layout.swift` draws the background and writes the volume's `.DS_Store`
directly, so packaging never scripts Finder. The `.DS_Store` bookmark to the background names the
image's own volume, so the layout must happen on the mounted image, not on the staging folder.

A self-signed DMG is never notarized, so it is for the Mac that built it, not for sharing.
