import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  const UserEntity({required this.id, required this.email, this.userName});

  final String id;
  final String email;
  final String? userName;

  @override
  List<Object?> get props => [id, email, userName];
}
