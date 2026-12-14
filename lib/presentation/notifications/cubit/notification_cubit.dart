import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmex/domain/entities/notification_entities.dart';
import 'package:pharmex/domain/repositories/notification_repository.dart';
import 'package:pharmex/presentation/notifications/cubit/notification_state.dart';
import 'package:url_launcher/url_launcher.dart';

typedef NotificationRouteNavigator = void Function(String route);
typedef NotificationUrlLauncher = Future<bool> Function(Uri uri);

class NotificationCubit extends Cubit<NotificationState> {
  NotificationCubit(
    this._repository, {
    NotificationRouteNavigator? onNavigate,
    NotificationUrlLauncher? urlLauncher,
  })  : _onNavigate = onNavigate,
        _urlLauncher = urlLauncher,
        super(const NotificationState());

  final NotificationRepository _repository;
  NotificationRouteNavigator? _onNavigate;
  final NotificationUrlLauncher? _urlLauncher;

  StreamSubscription<NotificationPayload>? _tapSub;
  final Set<String> _handledKeys = <String>{};

  void attachNavigator(NotificationRouteNavigator navigator) {
    _onNavigate = navigator;
  }

  Future<void> initialize() async {
    if (state.initialized) return;

    final permissionStatus = await _repository.initialize();
    _tapSub ??= _repository.onNotificationTap.listen(handleNotificationTap);

    emit(
      state.copyWith(
        initialized: true,
        permissionStatus: permissionStatus,
      ),
    );

    final initial = await _repository.getInitialNotification();
    if (initial != null) {
      await handleNotificationTap(initial);
    }
  }

  Future<void> handleNotificationTap(NotificationPayload payload) async {
    final key = payload.deduplicationKey;
    if (_handledKeys.contains(key)) {
      return;
    }
    _handledKeys.add(key);

    emit(state.copyWith(lastHandledPayload: payload));

    if (payload.hasValidHttpsUrl) {
      final uri = Uri.parse(payload.url.trim());
      try {
        if (_urlLauncher != null) {
          await _urlLauncher(uri);
        } else {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      } catch (_) {}
      return;
    }

    final route = payload.resolveRoute();
    _onNavigate?.call(route);
  }

  @override
  Future<void> close() async {
    await _tapSub?.cancel();
    return super.close();
  }
}
