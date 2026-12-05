# The Sorting Room

Brick Warehouse is a relaxed sorting game with one million pieces across 500
deliveries. Choose from three waiting boxes, click a stack on the worktable,
and file it at its fixed room, shelf, colour and tray address. Each tray holds
100 pieces. Additional trays appear automatically as you file more pieces.

The game uses an illustrative catalogue of brick shapes and colours.

## Install and update

Download the Mac ZIP from Releases, unzip it, and move The Sorting Room.app
to Applications. The app menu’s **Check for Updates…** opens GitHub Releases.
Replace the app with a newer download to update.

Both games save in ~/Library/Application Support/The Sorting Room, outside
the app. Use **Open Municipal Archive** in the app menu to return to the
original 24,000-record game and its save.

The build is ad hoc signed and lacks Apple Developer ID notarization.
Gatekeeper may flag the download.

## Build

On macOS with Xcode Command Line Tools, run `bash mac/build.sh 0.2.0`.
The ZIP in dist works on Apple silicon and Intel Macs running macOS 11 or later.

GitHub Actions builds main and publishes the warehouse release as v0.2.0.
Push a new version tag to build and publish a subsequent update.
