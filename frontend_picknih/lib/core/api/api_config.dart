class ApiConfig {
  // Override with --dart-define=API_BASE_URL=http://<computer-ip>:3000/api.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.1.10:3000/api',
  );
}
