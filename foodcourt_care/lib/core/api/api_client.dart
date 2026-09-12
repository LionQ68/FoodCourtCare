import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import '../config/app_config.dart';
import 'secure_storage_service.dart';

class ApiClient {
  final Dio dio;
  final SecureStorageService _secureStorage;
  bool _isRefreshing = false;
  Completer<String?>? _refreshTokenCompleter;

  ApiClient(this._secureStorage)
      : dio = Dio(
          BaseOptions(
            baseUrl: AppConfig.apiBaseUrl,
            connectTimeout: AppConfig.connectTimeout,
            receiveTimeout: AppConfig.receiveTimeout,
            sendTimeout: AppConfig.receiveTimeout,
          ),
        ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // Set extra default values for retry logic
          options.extra['retry_count'] ??= 0;
          options.extra['max_retries'] ??= 3;

          final token = await _secureStorage.getToken();
          options.headers['Accept'] = 'application/json';
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (DioException error, handler) async {
          final requestOptions = error.requestOptions;
          final int retryCount = requestOptions.extra['retry_count'] as int? ?? 0;
          final int maxRetries = requestOptions.extra['max_retries'] as int? ?? 3;

          // 1. Handle 401 Unauthorized - Attempt Token Refresh via Autologin
          if (error.response?.statusCode == 401 && !requestOptions.path.contains('/auth/login')) {
            String? newToken;
            
            try {
              if (_isRefreshing) {
                // Wait for the existing refresh operation to complete
                newToken = await _refreshTokenCompleter?.future;
              } else {
                _isRefreshing = true;
                _refreshTokenCompleter = Completer<String?>();
                
                final credentials = await _secureStorage.getCredentials();
                if (credentials != null) {
                  // Perform token refresh using a clean isolated Dio instance to avoid recursive loops
                  final refreshDio = Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl));
                  final response = await refreshDio.post(
                    '/auth/login',
                    data: {
                      'email': credentials['email'],
                      'password': credentials['password'],
                    },
                  );
                  
                  final data = response.data as Map<String, dynamic>;
                  if (data['success'] == true && data.containsKey('access_token')) {
                    newToken = data['access_token'] as String;
                    await _secureStorage.saveToken(newToken);
                    _refreshTokenCompleter?.complete(newToken);
                  } else {
                    _refreshTokenCompleter?.complete(null);
                  }
                } else {
                  _refreshTokenCompleter?.complete(null);
                }
              }
            } catch (_) {
              _refreshTokenCompleter?.complete(null);
            } finally {
              _isRefreshing = false;
            }

            newToken = await _refreshTokenCompleter?.future;
            
            if (newToken != null && newToken.isNotEmpty) {
              // Retry failed request with new token
              requestOptions.headers['Authorization'] = 'Bearer $newToken';
              try {
                final response = await dio.fetch(requestOptions);
                return handler.resolve(response);
              } on DioException catch (retryError) {
                return handler.next(retryError);
              }
            } else {
              // Refresh failed, clear session and force logout
              await _secureStorage.deleteToken();
              await _secureStorage.deleteCredentials();
            }
          }

          // 2. Exponential Backoff Retry for connection timeout or transient network failures
          final isTransientError = error.type == DioExceptionType.connectionTimeout ||
              error.type == DioExceptionType.sendTimeout ||
              error.type == DioExceptionType.receiveTimeout ||
              error.type == DioExceptionType.connectionError;

          if (isTransientError && retryCount < maxRetries) {
            final nextRetryCount = retryCount + 1;
            requestOptions.extra['retry_count'] = nextRetryCount;

            // Exponential delay: 1s, 2s, 4s...
            final int delayMs = (1 << nextRetryCount) * 1000;
            await Future.delayed(Duration(milliseconds: delayMs));

            try {
              final response = await dio.fetch(requestOptions);
              return handler.resolve(response);
            } on DioException catch (retryError) {
              return handler.next(retryError);
            }
          }

          return handler.next(error);
        },
      ),
    );

    // Logging interceptor for clean console prints
    dio.interceptors.add(
      PrettyDioLogger(
        requestHeader: true,
        requestBody: true,
        responseBody: true,
        responseHeader: false,
        error: true,
        compact: true,
        maxWidth: 90,
      ),
    );
  }

  String handleDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
        return 'หมดเวลาเชื่อมต่อกับเซิร์ฟเวอร์ กรุณาตรวจสอบการเชื่อมต่อของคุณ';
      case DioExceptionType.sendTimeout:
        return 'หมดเวลาส่งข้อมูลไปยังเซิร์ฟเวอร์ กรุณาลองใหม่อีกครั้ง';
      case DioExceptionType.receiveTimeout:
        return 'หมดเวลารับข้อมูลจากเซิร์ฟเวอร์ กรุณาลองใหม่อีกครั้ง';
      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        final responseData = error.response?.data;
        if (responseData is Map<String, dynamic> && responseData.containsKey('message')) {
          return responseData['message'] as String;
        }
        if (statusCode == 401) {
          return 'การเข้าสู่ระบบหมดอายุ กรุณาเข้าสู่ระบบใหม่';
        } else if (statusCode == 403) {
          return 'คุณไม่มีสิทธิ์เข้าถึงข้อมูลส่วนนี้';
        } else if (statusCode == 404) {
          return 'ไม่พบข้อมูลหรือเส้นทางที่ต้องการค้นหาบนระบบ';
        } else if (statusCode == 422) {
          return 'ข้อมูลที่ส่งไปไม่ถูกต้อง กรุณาตรวจสอบข้อมูลอีกครั้ง';
        } else if (statusCode == 500) {
          return 'เกิดข้อผิดพลาดจากทางเซิร์ฟเวอร์ กรุณาลองใหม่ภายหลัง';
        }
        return 'เกิดข้อผิดพลาดจากเซิร์ฟเวอร์ รหัส: $statusCode';
      case DioExceptionType.cancel:
        return 'การเชื่อมต่อถูกยกเลิกโดยระบบ';
      case DioExceptionType.connectionError:
        return 'ไม่สามารถเชื่อมต่ออินเทอร์เน็ตได้ กรุณาตรวจสอบความแรงสัญญาณ';
      default:
        return 'เกิดข้อผิดพลาดในการเชื่อมต่อเครือข่าย กรุณาลองใหม่อีกครั้ง';
    }
  }
}

final apiClientProvider = Provider<ApiClient>((ref) {
  final secureStorage = ref.watch(secureStorageServiceProvider);
  return ApiClient(secureStorage);
});
