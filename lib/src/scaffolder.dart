import 'dart:io';

import 'templates.dart';

/// One outcome line for the setup report.
enum ChangeKind { created, updated, skipped, warning }

class Change {
  final ChangeKind kind;
  final String message;
  Change(this.kind, this.message);

  String get glyph => switch (kind) {
        ChangeKind.created => '＋',
        ChangeKind.updated => '～',
        ChangeKind.skipped => '·',
        ChangeKind.warning => '!',
      };
}

/// Injects the network-config feature into a Flutter project at [root].
class Scaffolder {
  static const defaultStorageKey = 'netlink_saved_server_v1';

  final Directory root;

  /// `shared_preferences` key the generated store persists under.
  final String storageKey;

  final List<Change> changes = [];

  Scaffolder(String path, {String? storageKey})
      : root = Directory(path),
        storageKey = (storageKey == null || storageKey.trim().isEmpty)
            ? defaultStorageKey
            : storageKey.trim();

  static const _androidPermissions = <String>[
    'android.permission.INTERNET',
    'android.permission.ACCESS_NETWORK_STATE',
    'android.permission.ACCESS_WIFI_STATE',
    'android.permission.CHANGE_WIFI_MULTICAST_STATE',
  ];

  static const _plistBlock = '''
	<key>NSLocalNetworkUsageDescription</key>
	<string>This app discovers servers on your local network.</string>
	<key>NSBonjourServices</key>
	<array>
		<string>_ws._tcp</string>
		<string>_http._tcp</string>
	</array>''';

  File _file(String relative) => File('${root.path}/$relative');

  /// Runs the full setup. Throws [ScaffoldException] if [root] isn't a Flutter
  /// project.
  /// Set once we own `main.dart`, so the default widget test can be refreshed
  /// to match (the stock test references the template's now-removed class).
  bool _tookOverMain = false;

  Future<void> run() async {
    _assertFlutterProject();
    await _writeFeatureFiles();
    await _ensurePubspecDeps();
    await _wireMainDart();
    await _refreshWidgetTest();
    await _patchAndroidManifest();
    await _patchInfoPlist();
  }

  String _packageName() {
    final m = RegExp(r'^name:\s*(\S+)', multiLine: true)
        .firstMatch(_file('pubspec.yaml').readAsStringSync());
    return m?.group(1) ?? 'app';
  }

  void _assertFlutterProject() {
    final pubspec = _file('pubspec.yaml');
    if (!pubspec.existsSync()) {
      throw ScaffoldException(
          'No pubspec.yaml at ${root.path} — is this a Flutter project?');
    }
    if (!pubspec.readAsStringSync().contains('flutter:')) {
      throw ScaffoldException(
          '${pubspec.path} does not look like a Flutter package.');
    }
  }

  // ── lib/netlink/*.dart ─────────────────────────────────────────────────────
  Future<void> _writeFeatureFiles() async {
    for (final entry in generatedFeatureFiles.entries) {
      final f = _file('lib/${entry.key}');
      final existed = f.existsSync();
      await f.parent.create(recursive: true);
      final content = entry.value.replaceAll('__STORAGE_KEY__', storageKey);
      await f.writeAsString(content);
      changes.add(Change(existed ? ChangeKind.updated : ChangeKind.created,
          'lib/${entry.key}'));
    }
    changes.add(Change(ChangeKind.updated, "local storage key → '$storageKey'"));
  }

  // ── pubspec dependencies ────────────────────────────────────────────────────
  Future<void> _ensurePubspecDeps() async {
    final f = _file('pubspec.yaml');
    var text = await f.readAsString();
    final deps = {
      'bonsoir': '^7.1.4',
      'shared_preferences': '^2.3.3',
    };
    final missing = deps.entries
        .where((e) => !RegExp('^  ${e.key}:', multiLine: true).hasMatch(text))
        .toList();
    if (missing.isEmpty) {
      changes.add(Change(ChangeKind.skipped, 'pubspec.yaml deps already present'));
      return;
    }
    final insertion =
        missing.map((e) => '  ${e.key}: ${e.value}').join('\n');
    final depsMatch = RegExp(r'^dependencies:[^\n]*\n', multiLine: true)
        .firstMatch(text);
    if (depsMatch == null) {
      throw ScaffoldException('Could not find a `dependencies:` block in pubspec.yaml');
    }
    text = text.replaceRange(depsMatch.end, depsMatch.end, '$insertion\n');
    await f.writeAsString(text);
    changes.add(Change(ChangeKind.updated,
        'pubspec.yaml → added ${missing.map((e) => e.key).join(', ')}'));
  }

  // ── default route (lib/main.dart) ──────────────────────────────────────────
  Future<void> _wireMainDart() async {
    final f = _file('lib/main.dart');
    if (!f.existsSync()) {
      await f.writeAsString(mainDartTemplate);
      _tookOverMain = true;
      changes.add(Change(ChangeKind.created, 'lib/main.dart (default route)'));
      return;
    }
    final text = await f.readAsString();
    if (text.contains('NetworkConfigScreen')) {
      changes.add(Change(ChangeKind.skipped,
          'lib/main.dart already routes to NetworkConfigScreen'));
      return;
    }
    // Preserve the original, then take over the entry point.
    final backup = _file('lib/main.dart.netlink.bak');
    await backup.writeAsString(text);
    await f.writeAsString(mainDartTemplate);
    _tookOverMain = true;
    changes.add(Change(ChangeKind.updated,
        'lib/main.dart → NetworkConfigScreen as default route '
        '(original saved to lib/main.dart.netlink.bak)'));
  }

  // ── default widget test ─────────────────────────────────────────────────────
  Future<void> _refreshWidgetTest() async {
    if (!_tookOverMain) return;
    final f = _file('test/widget_test.dart');
    if (!f.existsSync()) return;
    final text = await f.readAsString();
    // Only touch the stock `flutter create` test (references the removed
    // template app / counter); leave a hand-written suite alone.
    if (!text.contains('MyApp') && !text.contains('counter')) {
      changes.add(Change(ChangeKind.warning,
          'test/widget_test.dart left as-is — update it to match the new main.dart'));
      return;
    }
    await f.writeAsString(
        widgetTestTemplate.replaceAll('__PKG__', _packageName()));
    changes.add(Change(
        ChangeKind.updated, 'test/widget_test.dart → network screen smoke test'));
  }

  // ── Android permissions ─────────────────────────────────────────────────────
  Future<void> _patchAndroidManifest() async {
    final f = _file('android/app/src/main/AndroidManifest.xml');
    if (!f.existsSync()) {
      changes.add(Change(ChangeKind.warning,
          'android manifest not found — skipped Android permissions'));
      return;
    }
    var text = await f.readAsString();
    final missing = _androidPermissions
        .where((p) => !text.contains('android:name="$p"'))
        .toList();
    if (missing.isEmpty) {
      changes.add(Change(
          ChangeKind.skipped, 'AndroidManifest.xml permissions already present'));
      return;
    }
    final lines = missing
        .map((p) => '    <uses-permission android:name="$p"/>')
        .join('\n');
    // Insert just before <application …>.
    final appTag = RegExp(r'^\s*<application', multiLine: true).firstMatch(text);
    if (appTag != null) {
      text = text.replaceRange(appTag.start, appTag.start, '$lines\n');
    } else {
      // Fall back to right after the opening <manifest …> tag.
      final manifestTag = RegExp(r'<manifest[^>]*>').firstMatch(text);
      if (manifestTag == null) {
        changes.add(Change(ChangeKind.warning,
            'could not parse AndroidManifest.xml — add permissions manually'));
        return;
      }
      text = text.replaceRange(manifestTag.end, manifestTag.end, '\n$lines');
    }
    await f.writeAsString(text);
    changes.add(Change(ChangeKind.updated,
        'AndroidManifest.xml → added ${missing.length} permission(s)'));
  }

  // ── iOS Info.plist (Local Network + Bonjour) ────────────────────────────────
  Future<void> _patchInfoPlist() async {
    final f = _file('ios/Runner/Info.plist');
    if (!f.existsSync()) {
      changes.add(Change(ChangeKind.warning,
          'ios/Runner/Info.plist not found — skipped iOS keys'));
      return;
    }
    var text = await f.readAsString();
    if (text.contains('NSBonjourServices')) {
      changes.add(Change(
          ChangeKind.skipped, 'Info.plist already declares NSBonjourServices'));
      return;
    }
    final closeIdx = text.lastIndexOf('</dict>');
    if (closeIdx < 0) {
      changes.add(Change(ChangeKind.warning,
          'could not parse Info.plist — add the Bonjour keys manually'));
      return;
    }
    text = text.replaceRange(closeIdx, closeIdx, '$_plistBlock\n');
    await f.writeAsString(text);
    changes.add(Change(ChangeKind.updated,
        'Info.plist → added NSLocalNetworkUsageDescription + NSBonjourServices'));
  }
}

class ScaffoldException implements Exception {
  final String message;
  ScaffoldException(this.message);
  @override
  String toString() => message;
}
