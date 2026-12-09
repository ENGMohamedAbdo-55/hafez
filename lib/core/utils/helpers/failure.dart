import 'package:equatable/equatable.dart';

/// Base failure type for typed repository and service results.
abstract class Failure extends Equatable {
  const Failure(this.message);

  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}

class DatabaseFailure extends Failure {
  const DatabaseFailure(super.message);
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

class FileStorageFailure extends Failure {
  const FileStorageFailure(super.message);
}

class BackupFailure extends Failure {
  const BackupFailure(super.message);
}

class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message);
}
