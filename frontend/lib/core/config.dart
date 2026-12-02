/// Build-time configuration:  flutter build web --dart-define=API_BASE=/api/v1
class AppConfig {
  static const apiBase = String.fromEnvironment('API_BASE', defaultValue: '/api/v1');
  static const defaultBioLimit = 100;
  static const maxFavorites = 1000;
  static const maxHistory = 200;
}
