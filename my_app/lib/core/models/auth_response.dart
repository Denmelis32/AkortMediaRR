// lib/core/models/auth_response.dart
import 'package:my_app/core/models/user_model.dart';


class AuthResponse {
  final bool success;
  final String message;
  final String? token;
  final User? user;
  final Map<String, dynamic>? data;

  AuthResponse({
    required this.success,
    required this.message,
    this.token,
    this.user,
    this.data,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      success: json['success'] ?? false,
      message: json['message'] ?? '',
      token: json['token'] ?? json['data']?['token'],
      user: json['user'] != null
          ? User.fromJson(json['user'])
          : json['data']?['user'] != null
          ? User.fromJson(json['data']['user'])
          : null,
      data: json['data'],
    );
  }
}