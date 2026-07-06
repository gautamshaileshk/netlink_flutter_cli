# netlink

A scaffolding CLI that drops a **Bonjour/mDNS network-config screen** into any
Flutter app. One command generates the UI (with a **Scan network** button),
wires it as the **default route**, and writes the platform permissions mDNS
needs on Android and iOS.

## What it does

Run inside (or against) a Flutter project and `netlink setup`:

1. Generates the feature into `lib/netlink/`:
   - `network_config_screen.dart` — the UI: a scan button, a discovered-server
     list, tap-to-save, and a saved-server banner.
   - `mdns_discovery.dart` — parallel Bonjour discovery via `bonsoir`
     (native `NsdManager` / `NSNetServiceBrowser`).
   - `models.dart` — `Protocol`, `DiscoveredDevice`, `SavedServer`.
   - `server_store.dart` — saves the selected server locally via
     `shared_preferences`.
2. Adds `bonsoir` + `shared_preferences` to `pubspec.yaml`.
3. Sets `NetworkConfigScreen` as the app's **default route** in `lib/main.dart`
   (backs the original up to `lib/main.dart.netlink.bak`; refreshes the stock
   `test/widget_test.dart`).
4. **Android** — adds to `AndroidManifest.xml`:
   `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`,
   `CHANGE_WIFI_MULTICAST_STATE`.
5. **iOS** — adds to `Info.plist`:
   `NSLocalNetworkUsageDescription` and `NSBonjourServices`
   (`_ws._tcp`, `_http._tcp`).

Re-running is idempotent: it re-writes only the generated `lib/netlink/` files
and skips anything already in place.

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
