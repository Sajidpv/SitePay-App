import 'package:uuid/uuid.dart';

/// Id generation (web `uid()`): random v4 UUIDs. Replace [Ids.next] in tests.
class Ids {
  Ids._();
  static const Uuid _uuid = Uuid();
  static String Function() next = () => _uuid.v4();
}
