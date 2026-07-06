// Package-named entry point so `dart run netlink_cli setup` works (without the
// `:netlink` suffix). Forwards to the real CLI in netlink.dart.
import 'netlink.dart' as cli;

Future<void> main(List<String> args) => cli.main(args);
