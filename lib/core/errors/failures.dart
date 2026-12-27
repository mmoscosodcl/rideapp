import 'package:equatable/equatable.dart';

/// Base failure class for domain/repository error handling.
abstract class Failure extends Equatable {
  const Failure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  List<Object?> get props => [message, code];
}

class AuthFailure extends Failure {
  const AuthFailure(super.message, {super.code});
}

class FirestoreFailure extends Failure {
  const FirestoreFailure(super.message, {super.code});
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message, {super.code});
}
