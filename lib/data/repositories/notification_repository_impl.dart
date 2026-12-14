import 'package:pharmex/core/notifications/notification_service.dart';
import 'package:pharmex/domain/entities/notification_entities.dart';
import 'package:pharmex/domain/repositories/notification_repository.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  NotificationRepositoryImpl(this._service);

  final NotificationService _service;

  @override
  Future<NotificationPermissionStatus> initialize() => _service.initialize();

  @override
  Stream<NotificationPayload> get onNotificationTap => _service.onNotificationTap;

  @override
  Future<NotificationPayload?> getInitialNotification() =>
      _service.getInitialNotification();

  @override
  Future<void> dispose() => _service.dispose();
}
