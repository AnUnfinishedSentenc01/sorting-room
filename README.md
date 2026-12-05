# The Sorting Room

A quiet sorting game with 24,000 records. Play offline in a native Mac window.

## Install and update

Download the Mac ZIP from this repository’s Releases page, unzip it, and move The
Sorting Room.app to Applications. The app menu’s **Check for Updates…** opens
GitHub Releases in your browser. Sign in to GitHub to access releases from a
private repository. Replace the app with the newer download when you update.
Saves live in ~/Library/Application Support/The Sorting Room, outside the app.
Export and import also work with save files from the HTML edition.

The build is ad hoc signed and lacks Apple Developer ID notarization. Gatekeeper
may prevent a downloaded build from opening. For standard distribution, sign
with a Developer ID Application certificate and notarize the build.

## Build

On macOS with Xcode Command Line Tools, run `bash mac/build.sh 0.1.0`.
The ZIP in dist contains a universal app for Apple silicon and Intel Macs.

GitHub Actions builds main and publishes the first release as v0.1.0.
Push a new version tag such as v0.2.0 to build and publish an update. The release job needs permission to write repository contents.
