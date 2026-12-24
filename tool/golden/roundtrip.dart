// Dart half of the round-trip check: web backup -> Dart restore -> Dart export.
// usage: dart run tool/golden/roundtrip.dart <in.json> <out.json>
import 'dart:io';

import 'package:sitepay/data/backup_codec.dart';

void main(List<String> args) {
  final text = File(args[0]).readAsStringSync();
  final plan = decodeBackup(text);
  if (!plan.isOk) {
    stderr.writeln('restore refused: ${plan.error}');
    exit(2);
  }
  File(args[1]).writeAsStringSync(encodeBackup(plan.state!));
  stdout.writeln('ok dropped=${plan.dropped}');
}
