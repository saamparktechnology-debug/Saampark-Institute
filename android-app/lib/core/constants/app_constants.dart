class AppConstants {
  AppConstants._();

  static const String appName = 'Saampark';
  static const String appSubtitle = 'Student Learning Portal';

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://apiedu.saampark.com/api/v1',
  );
}
