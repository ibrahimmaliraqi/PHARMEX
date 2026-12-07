class AppException implements Exception {
  const AppException(this.code, this.message, {this.details});

  final String code;
  final String message;
  final Map<String, dynamic>? details;

  @override
  String toString() => 'AppException($code): $message';
}

class NetworkException extends AppException {
  const NetworkException([String message = 'Network error'])
      : super('NETWORK_ERROR', message);
}

class UnauthorizedException extends AppException {
  const UnauthorizedException([String message = 'Unauthorized'])
      : super('UNAUTHORIZED', message);
}

class DeviceUnauthorizedException extends AppException {
  const DeviceUnauthorizedException({
    required String message,
    this.registeredDeviceName,
    this.registeredPlatform,
    this.sameFingerprintReinstall = false,
  }) : super('DEVICE_UNAUTHORIZED', message);

  final String? registeredDeviceName;
  final String? registeredPlatform;
  final bool sameFingerprintReinstall;
}

class SubscriptionRequiredException extends AppException {
  const SubscriptionRequiredException([
    String message = 'Active subscription required',
  ]) : super('SUBSCRIPTION_REQUIRED', message);
}

class InsufficientStockException extends AppException {
  const InsufficientStockException({
    required this.medicineName,
    required this.availableQuantity,
  }) : super(
          'INSUFFICIENT_STOCK',
          'Insufficient stock for $medicineName (available: $availableQuantity)',
        );

  final String medicineName;
  final int availableQuantity;
}

class PaymentGatewayException extends AppException {
  const PaymentGatewayException(super.code, super.message);
}

class ValidationAppException extends AppException {
  const ValidationAppException(String message)
      : super('VALIDATION_ERROR', message);
}
