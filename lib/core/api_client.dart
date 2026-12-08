import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  // Android emulator uses 10.0.2.2 to reach your computer.
  // Chrome (web) uses localhost.
  static String get baseUrl {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000';
    }
    return 'http://localhost:3000';
  }

  final Dio dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {'Content-Type': 'application/json'},
    ),
  );

  // Turns any error into a short message the user can understand.
  static String errorMessage(Object error) {
    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return 'The server is taking too long. Please try again.';
        case DioExceptionType.connectionError:
          return 'Cannot connect to the server. Check that the backend is running.';
        default:
          break;
      }
      final data = error.response?.data;
      if (data is Map && data['message'] is String) {
        return data['message'] as String;
      }
      return 'Server error. Please try again.';
    }
    return 'Something went wrong. Please try again.';
  }
}