#!/usr/bin/env bash
# Fetches WireGuardKit (wireguard-apple) at a pinned commit into Vendor/ and
# patches its package manifest for Xcode 26. Run before `xcodegen generate`.
set -euo pipefail

REV=2fec12a6e1f6e3460b6ee483aa00ad29cddadab1
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEST="$ROOT/Vendor/wireguard-apple"

if [[ ! -d "$DEST/.git" ]]; then
  git clone --quiet https://github.com/WireGuard/wireguard-apple "$DEST"
fi
git -C "$DEST" checkout --quiet --force "$REV"

# The upstream manifest declares tools version 5.3, which Xcode 26 rejects
# for the .macOS(.v12) / .iOS(.v15) platform values it uses.
perl -pi -e 's/swift-tools-version:5\.3/swift-tools-version:5.9/' "$DEST/Package.swift"

echo "WireGuardKit ready at $DEST (rev ${REV:0:7})"
