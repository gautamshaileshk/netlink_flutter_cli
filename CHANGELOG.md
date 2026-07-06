## 1.0.0

- Initial release.
- `netlink setup` scaffolds a Bonjour/mDNS network-config screen into a Flutter app:
  - generates the UI (with a scan button), discovery, models, and local store into `lib/netlink/`;
  - wires `NetworkConfigScreen` as the default route in `lib/main.dart` (backs up the original);
  - adds `bonsoir` + `shared_preferences` to `pubspec.yaml`;
  - writes the required Android (`AndroidManifest.xml`) and iOS (`Info.plist`) permissions.
- Prompts for the local storage key (`--storage-key` to skip the prompt).
- Idempotent re-runs.
