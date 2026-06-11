import 'package:equatable/equatable.dart';

import '../../core/utils/json_utils.dart';

/// An authenticated user, as returned by the backend's /auth/* endpoints.
class User extends Equatable {
  const User({
    required this.id,
    required this.email,
    this.name = '',
  });

  final String id;
  final String email;
  final String name;

  String get displayName => name.isNotEmpty ? name : email.split('@').first;

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: JsonUtils.str(json['id'] ?? json['_id'] ?? json['sub']),
        email: JsonUtils.str(json['email']),
        name: JsonUtils.str(json['name']),
      );

  Map<String, dynamic> toJson() => {'id': id, 'email': email, 'name': name};

  @override
  List<Object?> get props => [id, email, name];
}
