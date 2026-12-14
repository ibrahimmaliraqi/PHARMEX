import 'dart:io';

import 'package:pharmex/core/error/app_exception.dart';
import 'package:pharmex/l10n/app_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ErrorMapper {
  const ErrorMapper._();

  static AppException mapException(Object error) {
    if (error is AppException) {
      return error;
    }

    if (error is SocketException) {
      return const NetworkException();
    }

    if (error is AuthException) {
      final msg = error.message;
      if (msg.toLowerCase().contains('invalid login')) {
        return const UnauthorizedException('INVALID_CREDENTIALS');
      }
      if (msg.toLowerCase().contains('email not confirmed')) {
        return const AppException('EMAIL_NOT_CONFIRMED', 'Email not confirmed');
      }
      return AppException('AUTH_ERROR', msg);
    }

    if (error is PostgrestException) {
      final msg = error.message;
      if (msg.contains('SUBSCRIPTION_REQUIRED')) {
        return const SubscriptionRequiredException();
      }
      if (msg.contains('DEVICE_NOT_VERIFIED')) {
        return const UnauthorizedException('DEVICE_NOT_VERIFIED');
      }
      if (msg.contains('INSUFFICIENT_STOCK:')) {
        final parts = msg.split('INSUFFICIENT_STOCK:').last.split(':');
        final medName = parts.isNotEmpty ? parts[0].trim() : '';
        final avail =
            parts.length > 1 ? int.tryParse(parts[1].trim()) ?? 0 : 0;
        return InsufficientStockException(
          medicineName: medName,
          availableQuantity: avail,
        );
      }
      if (msg.contains('INSUFFICIENT_BATCH_STOCK:')) {
        final availStr = msg.split('INSUFFICIENT_BATCH_STOCK:').last.trim();
        return InsufficientStockException(
          medicineName: '',
          availableQuantity: int.tryParse(availStr) ?? 0,
        );
      }
      if (error.code == '23505') {
        return AppException('DUPLICATE_RECORD', msg);
      }
      return AppException(error.code ?? 'DATABASE_ERROR', msg);
    }

    if (error is FunctionException) {
      final details = error.details;
      if (details is Map<String, dynamic>) {
        final errObj = details['error'];
        if (errObj is Map<String, dynamic>) {
          final code = errObj['code']?.toString() ?? 'FUNCTION_ERROR';
          final message = errObj['message']?.toString() ?? 'Request failed';
          final errDetails = errObj['details'] is Map<String, dynamic>
              ? errObj['details'] as Map<String, dynamic>
              : null;

          if (code == 'DEVICE_UNAUTHORIZED') {
            return DeviceUnauthorizedException(
              message: message,
              registeredDeviceName:
                  errDetails?['registeredDeviceName']?.toString(),
              registeredPlatform: errDetails?['registeredPlatform']?.toString(),
            );
          }
          if (code == 'PAYMENT_GATEWAY_NOT_CONFIGURED') {
            return PaymentGatewayException(code, message);
          }
          return AppException(code, message, details: errDetails);
        }
      }
      return AppException('FUNCTION_ERROR', error.reasonPhrase ?? 'Function error');
    }

    final text = error.toString();
    if (text.contains('SocketException') ||
        text.contains('Failed host lookup') ||
        text.contains('ClientException')) {
      return const NetworkException();
    }

    return AppException('UNKNOWN', text);
  }

  static String localizedMessage(AppLocalizations l10n, Object error) {
    final mapped = mapException(error);
    if (mapped is NetworkException) {
      return l10n.errorNetwork;
    }
    if (mapped is SubscriptionRequiredException) {
      return l10n.errorSubscriptionRequired;
    }
    if (mapped is InsufficientStockException) {
      return l10n.insufficientStockError;
    }
    if (mapped is PaymentGatewayException &&
        mapped.code == 'PAYMENT_GATEWAY_NOT_CONFIGURED') {
      return l10n.errorPaymentGatewayUnavailable;
    }
    if (mapped is UnauthorizedException) {
      if (mapped.message == 'INVALID_CREDENTIALS') {
        return l10n.errorUnauthorized;
      }
      return l10n.errorUnauthorized;
    }
    if (mapped is DeviceUnauthorizedException) {
      return l10n.deviceBlockedMessage(
        mapped.registeredDeviceName ?? 'Unknown Device',
      );
    }
    if (mapped.code == 'INVALID_OTP' ||
        mapped.code == 'OTP_EXPIRED' ||
        mapped.code == 'DEVICE_CHANGE_ALREADY_USED') {
      return l10n.errorInvalidOrExpiredOtp;
    }
    if (mapped.code == 'TOO_MANY_ATTEMPTS') {
      return l10n.errorTooManyOtpAttempts;
    }
    if (mapped.code == 'OTP_RATE_LIMITED') {
      return l10n.errorOtpRateLimited;
    }
    if (mapped.message.isNotEmpty && mapped.code != 'UNKNOWN') {
      return mapped.message;
    }
    return l10n.errorGeneric;
  }
}
