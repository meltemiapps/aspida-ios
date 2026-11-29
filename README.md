# Aspida for iOS

Free, open-source WireGuard VPN client with a Liquid Glass interface. Version 0.1 is the friends-and-family build: connect to an Aspida server, or to any standard WireGuard server, by importing or pasting its `.conf` configuration.

## What is in 0.1

| Area | Status |
| --- | --- |
| Connect screen with shield button, live status and session timer | Done |
| Import a `.conf` from Files, AirDrop or Mail, or paste one | Done |
| Kill switch (blocks traffic if the tunnel drops), off by default | Done |
| Privacy screen, remove server | Done |
| Tunnel extension on WireGuardKit, with no tunnel logging | Done |
| Liquid Glass on iOS 26, material fallback on iOS 18 to 25 | Done |
| Invite codes | Needs the Aspida Console (Phase 1) |
| QR scanning, several servers, Keychain storage for the private key | Planned for 0.2 |
| macOS app | Planned for 0.2, same codebase |

This code has not been compiled yet. It was written without access to a Mac, so expect a small number of fixes on the first Xcode build.

## One-off setup

Already in place on the Meltemi Apps account: paid Apple Developer Program (Team ID 6Q7HCLY6C6, individual enrolment), Xcode with Liquid Glass, XcodeGen, and the meltemiapps GitHub account.

Still to do:

1. **Create the app record** in App Store Connect: Apps, then New App, platform iOS, bundle ID `uk.co.meltemiapps.aspida`. The name "Aspida" may already be taken on the App Store; "Aspida VPN" is the fallback.
2. **Request App Store Connect API access** (Users and Access, then Integrations; the account currently shows "Request Access"). Once granted, create a team key with the **Admin** role and download the `.p8` file. This is only needed for automatic uploads; uploading from Xcode's Organizer works without it.
3. **Install Go 1.20** for the WireGuard bridge: `brew install go@1.20` and put it on your PATH.

To open the project in Xcode: `bash scripts/bootstrap.sh && xcodegen generate && open Aspida.xcodeproj`.
4. **Create the repository** `meltemiapps/aspida-ios` (GPL-3.0, like Epistoli and Aller-Retour) and push this folder.

The public App Store release of a VPN app needs an organisation enrolment (Guideline 5.4). Internal TestFlight testing works on the current individual account.

## Ship to TestFlight from your Mac

```bash
export ASPIDA_TEAM_ID=6Q7HCLY6C6
export ASC_KEY_ID=XXXXXXXXXX
export ASC_ISSUER_ID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
export ASC_KEY_PATH=~/keys/AuthKey_XXXXXXXXXX.p8
bash scripts/ship-testflight.sh
```

The script generates the Xcode project, fetches WireGuardKit, builds the Go part of WireGuard, signs with automatic signing through the API key, and uploads. Builds are marked for internal testing only.

## Ship automatically on every push

1. Push this folder to a GitHub repository.
2. In the repository settings, add these **secrets**: `ASPIDA_TEAM_ID`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, and `ASC_KEY_P8` (the full text of the `.p8` file).
3. The team and bundle IDs are already set in `Config/Shared.xcconfig`.
4. Every push to `main` now builds and uploads a new TestFlight build. You can also start it by hand from the Actions tab.

## After the first upload

- **Export compliance.** The first build shows "Missing Compliance" in TestFlight. Answer the encryption questions once in App Store Connect. Then add the matching `ITSAppUsesNonExemptEncryption` key to `project.yml` so later builds go straight through.
- **Testers.** Internal testers must be users on your App Store Connect team (up to 100). Add each friend under Users and Access with the minimum role, then add them to the internal testing group. External TestFlight testing goes through Beta App Review, where Guideline 5.4 applies.
- **Server configs.** On the London node, run `aspida-peer add device-01` to create a config. Send the `.conf` file by AirDrop or open it in Files, then import it in the app.

## Project layout

```
project.yml            XcodeGen definition: app, tunnel extension, WireGuard Go bridge
Config/Shared.xcconfig Team ID, bundle ID, version
App/                   SwiftUI app: Connect, Add server, Privacy, TunnelManager, Liquid Glass helpers
Tunnel/                PacketTunnelProvider on WireGuardKit
Shared/                wg-quick config parser used by both
scripts/               ship-testflight.sh and ExportOptions.plist
.github/workflows/     TestFlight workflow
```

Licence: GPL-3.0.
