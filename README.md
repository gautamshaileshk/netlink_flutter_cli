# netlink_cli

Companion CLI for the [`netlink`](https://pub.dev/packages/netlink) package. It
wires the packaged **Bonjour/mDNS network-config screen** into a Flutter app and
writes the platform permissions mDNS needs — so you don't hand-edit
`Info.plist` or your manifest.

> The feature itself lives in the `netlink` package (imported, not copied).
> This CLI just handles the wiring and permissions.

## What it does

Run inside (or against) a Flutter project — `netlink setup`:

1. Adds `netlink` to `pubspec.yaml` dependencies (skipped if already present).
2. Wires `NetworkConfigScreen` (from `package:netlink/netlink.dart`) as the
   app's **default route** in `lib/main.dart`, with the storage key you choose
   (backs the original up to `lib/main.dart.netlink.bak`; refreshes the stock
   `test/widget_test.dart`).
3. **Android** — adds to `AndroidManifest.xml`:
   `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`,
   `CHANGE_WIFI_MULTICAST_STATE`.
4. **iOS** — adds to `Info.plist`:
   `NSLocalNetworkUsageDescription` and `NSBonjourServices`
   (`_ws._tcp`, `_http._tcp`).

No feature source is copied into your `lib/` — only `main.dart` is wired.
Re-running is idempotent.

## Usage

```bash
cd netlink_cli
dart pub get

# scaffold into a Flutter project (prompts for the local storage key)
dart run bin/netlink.dart setup --path /path/to/flutter_app

# or, from inside the target project (defaults to ".")
dart run /path/to/netlink_cli/bin/netlink.dart setup
```

### Local storage key

`setup` asks which `shared_preferences` key the saved server is stored under
(press Enter to accept `netlink_saved_server_v1`). The chosen key is baked into
the generated `lib/netlink/server_store.dart`. Skip the prompt with a flag:

```bash
dart run bin/netlink.dart setup -p /path/to/flutter_app -k my_server_prefs
```

Optionally install it on your PATH:

```bash
dart pub global activate --source path .
netlink setup --path /path/to/flutter_app
```

Then, in the target app:

```bash
flutter pub get
flutter run     # opens on the Network screen — tap “Scan network”
```

## Discovered service types

| Protocol   | mDNS service type | URL scheme |
|------------|-------------------|------------|
| WebSocket  | `_ws._tcp`        | `ws://`    |
| Socket.IO  | `_http._tcp`      | `http://`  |

To highlight a specific server, set `_targetName` (a name prefix) in the
generated `lib/netlink/network_config_screen.dart`. Empty (default) lists every
discovered service.

## Notes

- `bonsoir` uses the native discovery APIs, so it works on real iOS devices
  under Local Network Privacy — but iOS only browses the Bonjour types declared
  in `NSBonjourServices`, which this CLI writes for you.
- Taking over `main.dart` makes the network screen the entry point. The
  original is preserved at `lib/main.dart.netlink.bak` — re-wire it as a route
  from the network screen if you want it back in the flow.
```
