import 'package:pharmex/domain/entities/notification_entities.dart';

abstract class NotificationRepository {
  Future<NotificationPermissionStatus> initialize();

  Stream<NotificationPayload> get onNotificationTap;

  Future<NotificationPayload?> getInitialNotification();

  Future<void> dispose();
}
