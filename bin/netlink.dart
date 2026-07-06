import 'dart:io';

import 'package:args/command_runner.dart';

import 'package:netlink_cli/src/scaffolder.dart';

Future<void> main(List<String> args) async {
  final runner = CommandRunner<void>(
    'netlink',
    'Inject a Bonjour/mDNS network-config screen into a Flutter app.',
  )..addCommand(SetupCommand());

  try {
    await runner.run(args);
  } on UsageException catch (e) {
    stderr.writeln(e);
    exit(64); // EX_USAGE
  } on ScaffoldException catch (e) {
    stderr.writeln('✗ $e');
    exit(1);
  }
}

class SetupCommand extends Command<void> {
  SetupCommand() {
    argParser
      ..addOption(
        'path',
        abbr: 'p',
        defaultsTo: '.',
        help: 'Path to the Flutter project root.',
      )
      ..addOption(
        'storage-key',
        abbr: 'k',
        help: 'shared_preferences key the saved server is stored under. '
            'Omit to be prompted (defaults to '
            '"${Scaffolder.defaultStorageKey}").',
      );
  }

  @override
  String get name => 'setup';

  @override
  String get description =>
      'Add the netlink package, wire NetworkConfigScreen as the default route, '
      'and add the required Android/iOS permissions.';

  @override
  Future<void> run() async {
    final path = argResults!['path'] as String;
    final storageKey =
        _resolveStorageKey(argResults!['storage-key'] as String?);
    final scaffolder = Scaffolder(path, storageKey: storageKey);

    stdout.writeln(
        'netlink → setting up network config in ${scaffolder.root.path}\n');
    await scaffolder.run();

    for (final c in scaffolder.changes) {
      stdout.writeln('  ${c.glyph}  ${c.message}');
    }

    stdout.writeln('\nDone. Next steps:');
    stdout.writeln('  1. flutter pub get');
    stdout.writeln(
        '  2. flutter run   (app opens on the Network screen — tap “Scan network”)');
    stdout.writeln(
        '\nTip: NetworkConfigScreen takes `targetName`, `scanTimeout`, `title`, '
        'and an `onSaved` callback — configure it in lib/main.dart.');
  }

  /// Uses `--storage-key` when given, otherwise prompts (Enter accepts the
  /// default). Falls back to the default on a non-interactive stdin.
  String _resolveStorageKey(String? fromFlag) {
    if (fromFlag != null && fromFlag.trim().isNotEmpty) return fromFlag.trim();

    const def = Scaffolder.defaultStorageKey;
    stdout.write('Local storage key for the saved server [$def]: ');
    // readLineSync() returns null at EOF (piped/closed stdin) without blocking,
    // so this stays safe in non-interactive runs.
    final input = stdin.readLineSync()?.trim();
    return (input == null || input.isEmpty) ? def : input;
  }
}
