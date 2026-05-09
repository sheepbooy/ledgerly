class AppException implements Exception {
  final String message;
  final String? code;
  final dynamic originalError;

  AppException(this.message, {this.code, this.originalError});

  @override
  String toString() => 'AppException: $message${code != null ? ' ($code)' : ''}';
}

class DatabaseException extends AppException {
  DatabaseException(super.message, {super.code, super.originalError});
}

class SyncException extends AppException {
  SyncException(super.message, {super.code, super.originalError});
}

class ConflictException extends SyncException {
  final dynamic localVersion;
  final dynamic cloudVersion;

  ConflictException({
    required this.localVersion,
    required this.cloudVersion,
  }) : super('Data conflict detected');
}

class AuthException extends AppException {
  AuthException(super.message, {super.code, super.originalError});
}

class ValidationException extends AppException {
  ValidationException(super.message, {super.code});
}

class NetworkException extends AppException {
  NetworkException(super.message, {super.code, super.originalError});
}
