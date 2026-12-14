import 'package:equatable/equatable.dart';
import 'package:pharmex/domain/entities/notification_entities.dart';

class NotificationState extends Equatable {
  const NotificationState({
    this.initialized = false,
    this.permissionStatus = NotificationPermissionStatus.denied,
    this.lastHandledPayload,
  });

  final bool initialized;
  final NotificationPermissionStatus permissionStatus;
  final NotificationPayload? lastHandledPayload;

  NotificationState copyWith({
    bool? initialized,
    NotificationPermissionStatus? permissionStatus,
    NotificationPayload? lastHandledPayload,
  }) {
    return NotificationState(
      initialized: initialized ?? this.initialized,
      permissionStatus: permissionStatus ?? this.permissionStatus,
      lastHandledPayload: lastHandledPayload ?? this.lastHandledPayload,
    );
  }

  @override
  List<Object?> get props => [
        initialized,
        permissionStatus,
        lastHandledPayload,
      ];
}
