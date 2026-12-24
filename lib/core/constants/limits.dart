/// Caps shared with the web sanitiser.
class Limits {
  Limits._();
  static const int maxRows = 20000;
  static const int maxRestoreBytes = 5 * 1024 * 1024;
  static const int estMax = 200;
  static const int estRows = 200;
  static const List<String> estKinds = ['labour', 'work', 'other'];
}
