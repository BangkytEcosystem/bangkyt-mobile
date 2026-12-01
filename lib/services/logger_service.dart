import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

/// Debug-only logging. Release builds log nothing, so no landmark or
/// session data can leak through logs.
abstract final class LoggerService {
  static final Logger _logger = Logger();

  static void v(dynamic message) {
    if (kDebugMode) _logger.t(message);
  }

  static void d(dynamic message) {
    if (kDebugMode) _logger.d(message);
  }

  static void i(dynamic message) {
    if (kDebugMode) _logger.i(message);
  }

  static void w(dynamic message) {
    if (kDebugMode) _logger.w(message);
  }

  static void e(dynamic message, [Object? error, StackTrace? stackTrace]) {
    if (kDebugMode) _logger.e(message, error: error, stackTrace: stackTrace);
  }

  static void f(dynamic message, [Object? error, StackTrace? stackTrace]) {
    if (kDebugMode) _logger.f(message, error: error, stackTrace: stackTrace);
  }
}
