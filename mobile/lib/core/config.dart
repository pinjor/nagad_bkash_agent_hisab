/// Build-time configuration, set with `--dart-define-from-file=env/<name>.json`.
class AppConfig {
  const AppConfig._();

  /// Base URL of the Hisab API. Defaults to production.
  static const String apiBase =
      String.fromEnvironment('API_BASE', defaultValue: 'https://hisab.apptriangle.com');
}
