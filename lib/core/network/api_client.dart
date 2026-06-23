import 'dart:io';
import 'package:dio/dio.dart';
import 'package:logger/logger.dart';

/// Custom network exceptions to map HTTP and transport errors into meaningful domain objects.
sealed class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, [this.statusCode]);

  @override
  String toString() => '$runtimeType: $message (Status: $statusCode)';
}

class NetworkException extends ApiException {
  NetworkException(String message) : super(message);
}

class UnauthorizedException extends ApiException {
  UnauthorizedException(String message) : super(message, 401);
}

class ForbiddenException extends ApiException {
  ForbiddenException(String message) : super(message, 403);
}

class NotFoundException extends ApiException {
  NotFoundException(String message) : super(message, 404);
}

class ValidationException extends ApiException {
  final Map<String, dynamic>? errors;
  ValidationException(String message, [this.errors]) : super(message, 422);
}

class ServerException extends ApiException {
  ServerException(String message, [int? statusCode]) : super(message, statusCode ?? 500);
}

class TimeoutException extends ApiException {
  TimeoutException(String message) : super(message);
}

class UnknownApiException extends ApiException {
  UnknownApiException(String message, [int? statusCode]) : super(message, statusCode);
}

/// A centralized networking wrapper using the [Dio] package.
///
/// Features customizable base URLs, custom header injection, and structured
/// mapping of [DioException] to domain [ApiException]s.
class ApiClient {
  final Dio _dio;
  final Logger _logger = Logger(
    printer: PrettyPrinter(
      methodCount: 0,
      errorMethodCount: 5,
      lineLength: 80,
      colors: true,
      printEmojis: true,
    ),
  );

  ApiClient({
    required String baseUrl,
    Map<String, dynamic>? defaultHeaders,
    Duration connectTimeout = const Duration(seconds: 15),
    Duration receiveTimeout = const Duration(seconds: 15),
  }) : _dio = Dio(
          BaseOptions(
            baseUrl: baseUrl,
            headers: {
              HttpHeaders.contentTypeHeader: 'application/json',
              HttpHeaders.acceptHeader: 'application/json',
              ...?defaultHeaders,
            },
            connectTimeout: connectTimeout,
            receiveTimeout: receiveTimeout,
          ),
        ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          _logger.d('API REQUEST[${options.method}] => PATH: ${options.path}\n'
              'HEADERS: ${options.headers}\n'
              'DATA: ${options.data}');
          return handler.next(options);
        },
        onResponse: (response, handler) {
          _logger.d('API RESPONSE[${response.statusCode}] => PATH: ${response.requestOptions.path}\n'
              'DATA: ${response.data}');
          return handler.next(response);
        },
        onError: (DioException e, handler) {
          _logger.e('API ERROR[${e.response?.statusCode}] => PATH: ${e.requestOptions.path}\n'
              'MESSAGE: ${e.message}\n'
              'RESPONSE: ${e.response?.data}');
          return handler.next(e);
        },
      ),
    );
  }

  /// Adds a global header (e.g. Bearer Token) dynamically.
  void setAuthToken(String token) {
    _dio.options.headers[HttpHeaders.authorizationHeader] = 'Bearer $token';
  }

  /// Clears the authorization header.
  void clearAuthToken() {
    _dio.options.headers.remove(HttpHeaders.authorizationHeader);
  }

  /// Perform a GET request.
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Perform a POST request.
  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Perform a PUT request.
  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.put<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Perform a DELETE request.
  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.delete<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Map [DioException] to standard custom [ApiException]s.
  ApiException _handleDioError(DioException error) {
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return TimeoutException('Connection to the server timed out.');
    }

    if (error.type == DioExceptionType.connectionError) {
      return NetworkException('Failed to connect to the server. Check your internet connection.');
    }

    final response = error.response;
    if (response != null) {
      final statusCode = response.statusCode;
      final data = response.data;
      String message = 'An unexpected error occurred.';

      if (data is Map && data.containsKey('message')) {
        message = data['message'].toString();
      } else if (data is Map && data.containsKey('error_description')) {
        message = data['error_description'].toString();
      } else if (data is String) {
        message = data;
      }

      switch (statusCode) {
        case 400:
          return ValidationException(message, data is Map<String, dynamic> ? data : null);
        case 401:
          return UnauthorizedException(message);
        case 403:
          return ForbiddenException(message);
        case 404:
          return NotFoundException(message);
        case 422:
          final Map<String, dynamic>? errors = data is Map<String, dynamic> && data.containsKey('errors')
              ? data['errors'] as Map<String, dynamic>?
              : null;
          return ValidationException(message, errors);
        case 500:
        case 502:
        case 503:
        case 504:
          return ServerException('Internal server error: $message', statusCode);
        default:
          return UnknownApiException(message, statusCode);
      }
    }

    return UnknownApiException(error.message ?? 'Unknown network error');
  }
}
