sealed class Failure {
  const Failure(this.message);
  final String message;
}

class OfflineFailure extends Failure {
  const OfflineFailure([super.message = 'No connection']);
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([super.message = 'Not allowed']);
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

class ServerFailure extends Failure {
  const ServerFailure(super.message);
}

class UnknownFailure extends Failure {
  const UnknownFailure(super.message);
}
