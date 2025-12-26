import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'network_exception.dart';

/// Abstract network client for making HTTP requests
/// This abstraction allows easy testing and swapping implementations
abstract class NetworkClient {
  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  });

  Future<Response> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  });
}

/// Dio implementation of NetworkClient
class DioNetworkClient implements NetworkClient {
  final Dio dio;

  DioNetworkClient({
    required this.dio,
    String? baseUrl,
    int connectTimeout = 30000,
    int receiveTimeout = 30000,
  }) {
    dio.options = BaseOptions(
      baseUrl: baseUrl ?? '',
      connectTimeout: Duration(milliseconds: connectTimeout),
      receiveTimeout: Duration(milliseconds: receiveTimeout),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    );

    // Add interceptors for logging (optional)
    dio.interceptors.add(
      LogInterceptor(
        requestBody: true,
        responseBody: true,
        logPrint: (obj) =>
            debugPrint(obj.toString()), // Use your preferred logger
      ),
    );
  }

  @override
  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await dio.get(
        path,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  @override
  Future<Response> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await dio.post(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Handle Dio errors and convert to appropriate exceptions
  Exception _handleError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return TimeoutException(error.message ?? 'Connection timeout');
      case DioExceptionType.badResponse:
        return HttpException(
          error.response?.statusCode ?? 0,
          error.response?.statusMessage ?? 'Unknown error',
        );
      case DioExceptionType.cancel:
        return RequestCancelledException(error.message ?? 'Request cancelled');
      case DioExceptionType.connectionError:
      case DioExceptionType.unknown:
      default:
        return NetworkException(error.message ?? 'Network error occurred');
    }
  }
}
