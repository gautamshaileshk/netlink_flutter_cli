## 2.0.0

- **Breaking:** `setup` no longer copies feature source into `lib/netlink/`.
  The network-config feature now lives in the `netlink` package. `setup` now:
  adds `netlink` as a dependency, wires `NetworkConfigScreen` (from
  `package:netlink/netlink.dart`) as the default route with the chosen storage
  key, and patches the Android + iOS permissions.

## 1.0.2

- Add a package-named entry point so the CLI can be run as
  `dart run netlink_cli setup` (without the `:netlink` suffix).

## 1.0.1

- Add a `4bnetlink` executable alias (alongside `netlink`) so global installs
  expose a branded command: `4bnetlink setup`.

## 1.0.0

- Initial release.
- `netlink setup` scaffolds a Bonjour/mDNS network-config screen into a Flutter app:
  - generates the UI (with a scan button), discovery, models, and local store into `lib/netlink/`;
  - wires `NetworkConfigScreen` as the default route in `lib/main.dart` (backs up the original);
  - adds `bonsoir` + `shared_preferences` to `pubspec.yaml`;
  - writes the required Android (`AndroidManifest.xml`) and iOS (`Info.plist`) permissions.
- Prompts for the local storage key (`--storage-key` to skip the prompt).
- Idempotent re-runs.
