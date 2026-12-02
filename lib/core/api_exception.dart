import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

/// A clean error with a message that is safe to show to the user.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  factory ApiException.fromDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiException('Connection timed out. Please try again.');
      case DioExceptionType.connectionError:
        return const ApiException('No internet connection.');
      case DioExceptionType.badCertificate:
        return const ApiException('Secure connection failed.');
      case DioExceptionType.cancel:
        return const ApiException('The request was cancelled.');
      case DioExceptionType.badResponse:
        return ApiException._fromResponse(e.response);
      default:
        if (e.error is SocketException) {
          return const ApiException('No internet connection.');
        }
        return const ApiException('Something went wrong. Please try again.');
    }
  }

  static ApiException _fromResponse(Response? response) {
    final code = response?.statusCode;

    // 1) Kitsu explains itself: errors[0].detail wins over everything.
    final detail = _firstErrorDetail(response?.data);
    if (detail != null) return ApiException(detail, statusCode: code);

    // 2) Otherwise, fall back to a message for the status code.
    if (code == 400) {
      return ApiException(
        'Bad request. Check the filters or the page size.',
        statusCode: code,
      );
    }
    if (code == 401) {
      return ApiException('Unauthorized. Please log in again.', statusCode: code);
    }
    if (code == 403) {
      return ApiException("You don't have permission to do this.", statusCode: code);
    }
    if (code == 404) {
      return ApiException('Requested data was not found.', statusCode: code);
    }
    if (code == 406) {
      return ApiException(
        "The server can't return the requested format (406). Check the Accept header.",
        statusCode: code,
      );
    }
    if (code == 429) {
      return ApiException('Too many requests. Slow down a little.', statusCode: code);
    }
    if (code != null && code >= 500) {
      return ApiException('Server error. Please try again later.', statusCode: code);
    }
    return ApiException('Unexpected error (${code ?? 'unknown'}).', statusCode: code);
  }

  static String? _firstErrorDetail(dynamic data) {
    try {
      final decoded = data is String ? jsonDecode(data) : data;
      if (decoded is Map) {
        final errors = decoded['errors'];
        if (errors is List && errors.isNotEmpty && errors.first is Map) {
          final first = errors.first as Map;
          for (final key in ['detail', 'title']) {
            final value = first[key];
            if (value is String && value.trim().isNotEmpty) return value.trim();
          }
        }
      }
    } catch (_) {
      // Body was not JSON: fall back to the status code message.
    }
    return null;
  }

  @override
  String toString() => message;
}
