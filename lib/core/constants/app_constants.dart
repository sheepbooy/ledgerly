class AppConstants {
  AppConstants._();

  // 应用信息
  static const String appName = 'Ledgerly';
  static const String appVersion = '1.0.0';

  // 数据库
  static const String dbName = 'ledgerly.db';
  static const int dbVersion = 1;

  // 同步
  static const int maxRetryCount = 3;
  static const Duration retryDelay1 = Duration(seconds: 1);
  static const Duration retryDelay2 = Duration(seconds: 3);
  static const Duration retryDelay3 = Duration(seconds: 10);
  static const Duration syncDebounce = Duration(seconds: 5);

  // NLP
  static const int maxTags = 10;
  static const int maxImages = 9;
  static const int maxNoteLength = 500;

  // 预算
  static const double budgetWarningThreshold = 0.8; // 80%
  static const double budgetExceedThreshold = 1.0; // 100%
}
