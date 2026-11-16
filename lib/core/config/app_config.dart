enum AppEnvironment { development, staging, production }

class AppConfig {
  const AppConfig._();

  static const String environmentName = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8081/api/v1',
  );

  static const String appName = 'SELA';

  static AppEnvironment get environment {
    return switch (environmentName) {
      'staging' => AppEnvironment.staging,
      'production' => AppEnvironment.production,
      _ => AppEnvironment.development,
    };
  }

  static bool get isDevelopment => environment == AppEnvironment.development;

  static String get environmentLabel {
    return switch (environment) {
      AppEnvironment.development => 'Development',
      AppEnvironment.staging => 'Staging',
      AppEnvironment.production => 'Production',
    };
  }
}
