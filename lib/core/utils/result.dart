/// Outcome of a validated use-case: either a value or an English message key
/// (pass it to `t(error, errorVars)` / `context.t(...)` to show it).
class Result<T> {
  const Result._(this.value, this.error, this.errorVars);
  const Result.ok(T v) : this._(v, null, null);
  const Result.fail(String message, [Map<String, Object?>? vars]) : this._(null, message, vars);

  final T? value;

  /// English text (the i18n key) of the validation error, or null when ok.
  final String? error;

  /// `{var}` values for [error].
  final Map<String, Object?>? errorVars;

  bool get isOk => error == null;
}
