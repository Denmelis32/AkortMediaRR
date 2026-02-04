abstract class Failure {
  final String message;

  Failure(this.message);

  @override
  String toString() => message;
}

// Ошибки сети
class ServerFailure extends Failure {
  ServerFailure(String message) : super(message);
}

class NetworkFailure extends Failure {
  NetworkFailure(String message) : super(message);
}

// Ошибки локального хранилища
class CacheFailure extends Failure {
  CacheFailure(String message) : super(message);
}

// Ошибки авторизации
class AuthenticationFailure extends Failure {
  AuthenticationFailure(String message) : super(message);
}

// Ошибки валидации
class ValidationFailure extends Failure {
  ValidationFailure(String message) : super(message);
}

// Ошибки бизнес-логики
class BusinessFailure extends Failure {
  BusinessFailure(String message) : super(message);
}

// Ошибки при загрузке изображений
class ImageUploadFailure extends Failure {
  ImageUploadFailure(String message) : super(message);
}
