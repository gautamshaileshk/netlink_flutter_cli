// Source the `netlink` CLI writes into a target app.
//
// Since the network-config feature now lives in the `netlink` package (added as
// a dependency), the CLI no longer copies feature files into the app. It only
// writes a thin `main.dart` that imports and uses the widget, plus a matching
// smoke test.

const String _generatedHeader =
    '// Wired by the netlink CLI. Edit freely.\n\n';

/// A Flutter `main.dart` that opens straight onto the packaged
/// `NetworkConfigScreen`. `__STORAGE_KEY__` is replaced with the chosen key.
const String mainDartTemplate = _generatedHeaderLiteral + r'''
import 'package:flutter/material.dart';
import 'package:netlink/netlink.dart';

void main() => runApp(const NetlinkApp());

class NetlinkApp extends StatelessWidget {
  const NetlinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Netlink',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blueAccent,
        brightness: Brightness.dark,
      ),
      // Default route → the packaged network-config screen.
      home: const NetworkConfigScreen(storageKey: '__STORAGE_KEY__'),
    );
  }
}
''';

/// Smoke test written alongside the template `main.dart`.
const String widgetTestTemplate = _generatedHeaderLiteral + r'''
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netlink/netlink.dart';

void main() {
  testWidgets('Network screen renders a scan button', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: NetworkConfigScreen()));
    expect(find.text('Scan network'), findsOneWidget);
  });
}
''';

// Raw-string entries can't interpolate, so the shared header is injected via
// string concatenation using this literal.
const String _generatedHeaderLiteral = _generatedHeader;
