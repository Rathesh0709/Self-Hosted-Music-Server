/// Domain-level failures surfaced to the UI layer.
class AppException implements Exception {
  const AppException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class NetworkException extends AppException {
  const NetworkException([super.message = 'No internet connection.']);
}

class ServerException extends AppException {
  const ServerException(super.message, {super.statusCode});
}

class NotFoundException extends AppException {
  const NotFoundException([super.message = 'Resource not found.'])
      : super();
}

class CacheException extends AppException {
  const CacheException([super.message = 'Local storage error.']);
}
