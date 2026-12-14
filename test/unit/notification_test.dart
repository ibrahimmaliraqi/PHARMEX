import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pharmex/core/notifications/notification_service.dart';
import 'package:pharmex/core/router/app_routes.dart';
import 'package:pharmex/domain/entities/notification_entities.dart';
import 'package:pharmex/domain/repositories/notification_repository.dart';
import 'package:pharmex/presentation/notifications/cubit/notification_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockNotificationRepository extends Mock
    implements NotificationRepository {}

class _MockFirebaseMessaging extends Mock implements FirebaseMessaging {}

class _MockLocalNotificationsPlugin extends Mock
    implements FlutterLocalNotificationsPlugin {}

class _MockAndroidNotificationsPlugin extends Mock
    implements AndroidFlutterLocalNotificationsPlugin {}

class _FakeInitializationSettings extends Fake
    implements InitializationSettings {}

class _FakeNotificationDetails extends Fake implements NotificationDetails {}

class _FakeAndroidNotificationChannel extends Fake
    implements AndroidNotificationChannel {}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeInitializationSettings());
    registerFallbackValue(_FakeNotificationDetails());
    registerFallbackValue(_FakeAndroidNotificationChannel());
  });

  group('NotificationPayload', () {
    test('validates HTTPS URLs strictly and rejects non-HTTPS URLs', () {
      const valid = NotificationPayload(
        title: 'Update',
        url: 'https://dawexa.app/update',
      );
      const httpUrl = NotificationPayload(
        title: 'Insecure',
        url: 'http://dawexa.app/update',
      );
      const jsUrl = NotificationPayload(
        title: 'XSS',
        url: 'javascript:alert(1)',
      );
      const emptyUrl = NotificationPayload(title: 'Empty');

      expect(valid.hasValidHttpsUrl, isTrue);
      expect(httpUrl.hasValidHttpsUrl, isFalse);
      expect(jsUrl.hasValidHttpsUrl, isFalse);
      expect(emptyUrl.hasValidHttpsUrl, isFalse);
    });

    test('resolves known types and falls back to dashboard for unknown types',
        () {
      expect(
        const NotificationPayload(type: 'medicines').resolveRoute(),
        AppRoutes.medicines,
      );
      expect(
        const NotificationPayload(type: 'expiry').resolveRoute(),
        AppRoutes.expiry,
      );
      expect(
        const NotificationPayload(type: 'pos').resolveRoute(),
        AppRoutes.pos,
      );
      expect(
        const NotificationPayload(type: 'app_update').resolveRoute(),
        AppRoutes.dashboard,
      );
      expect(
        const NotificationPayload(type: 'unknown_xyz').resolveRoute(),
        AppRoutes.dashboard,
      );
    });
  });

  group('NotificationCubit', () {
    late _MockNotificationRepository repo;
    late StreamController<NotificationPayload> tapController;

    setUp(() {
      repo = _MockNotificationRepository();
      tapController = StreamController<NotificationPayload>.broadcast();
      when(() => repo.onNotificationTap)
          .thenAnswer((_) => tapController.stream);
    });

    tearDown(() async {
      await tapController.close();
    });

    test('handles permission denial gracefully without crashing', () async {
      when(() => repo.initialize())
          .thenAnswer((_) async => NotificationPermissionStatus.denied);
      when(() => repo.getInitialNotification()).thenAnswer((_) async => null);

      final cubit = NotificationCubit(repo);
      await cubit.initialize();

      expect(cubit.state.initialized, isTrue);
      expect(cubit.state.permissionStatus, NotificationPermissionStatus.denied);
      await cubit.close();
    });

    test('handles terminated launch initial notification with HTTPS URL',
        () async {
      Uri? launched;
      final navigatedRoutes = <String>[];

      when(() => repo.initialize())
          .thenAnswer((_) async => NotificationPermissionStatus.granted);
      when(() => repo.getInitialNotification()).thenAnswer(
        (_) async => const NotificationPayload(
          messageId: 'msg-terminated-1',
          title: 'تحديث جديد',
          body: 'يتوفر إصدار جديد من DAWEXA',
          type: 'app_update',
          url: 'https://example.com/update',
        ),
      );

      final cubit = NotificationCubit(
        repo,
        onNavigate: navigatedRoutes.add,
        urlLauncher: (uri) async {
          launched = uri;
          return true;
        },
      );
      await cubit.initialize();

      expect(launched.toString(), 'https://example.com/update');
      expect(navigatedRoutes, isEmpty);
      await cubit.close();
    });

    test('routes internally when no URL or invalid URL, and prevents duplicate navigation',
        () async {
      final navigatedRoutes = <String>[];
      Uri? launched;

      when(() => repo.initialize())
          .thenAnswer((_) async => NotificationPermissionStatus.granted);
      when(() => repo.getInitialNotification()).thenAnswer((_) async => null);

      final cubit = NotificationCubit(
        repo,
        onNavigate: navigatedRoutes.add,
        urlLauncher: (uri) async {
          launched = uri;
          return true;
        },
      );
      await cubit.initialize();

      // 1. Notification without URL routes by type
      const noUrlPayload = NotificationPayload(
        messageId: 'msg-1',
        title: 'تنبيه صلاحية',
        body: 'أدوية قريبة الانتهاء',
        type: 'expiry',
      );
      tapController.add(noUrlPayload);
      await Future<void>.delayed(Duration.zero);

      // Duplicate tap with same messageId must be ignored
      tapController.add(noUrlPayload);
      await Future<void>.delayed(Duration.zero);

      expect(navigatedRoutes, [AppRoutes.expiry]);

      // 2. Notification with invalid (non-HTTPS) URL falls back to type/home
      tapController.add(
        const NotificationPayload(
          messageId: 'msg-2',
          title: 'Invalid URL',
          type: 'unknown_type',
          url: 'http://insecure.example.com',
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(launched, isNull);
      expect(navigatedRoutes, [AppRoutes.expiry, AppRoutes.dashboard]);

      await cubit.close();
    });
  });

  group('NotificationService', () {
    test('subscribes to dawexa_all once, avoids duplicate subscription, and re-subscribes on token refresh',
        () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final messaging = _MockFirebaseMessaging();
      final localPlugin = _MockLocalNotificationsPlugin();
      final androidPlugin = _MockAndroidNotificationsPlugin();
      final tokenRefreshController = StreamController<String>.broadcast();

      when(
        () => localPlugin.initialize(
          settings: any(named: 'settings'),
          onDidReceiveNotificationResponse:
              any(named: 'onDidReceiveNotificationResponse'),
        ),
      ).thenAnswer((_) async => true);
      when(
        () => localPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>(),
      ).thenReturn(androidPlugin);
      when(() => androidPlugin.createNotificationChannel(any()))
          .thenAnswer((_) async {});
      when(() => androidPlugin.requestNotificationsPermission())
          .thenAnswer((_) async => true);

      when(
        () => messaging.requestPermission(
          alert: any(named: 'alert'),
          badge: any(named: 'badge'),
          sound: any(named: 'sound'),
        ),
      ).thenAnswer(
        (_) async => const NotificationSettings(
          authorizationStatus: AuthorizationStatus.authorized,
          alert: AppleNotificationSetting.enabled,
          announcement: AppleNotificationSetting.notSupported,
          badge: AppleNotificationSetting.enabled,
          carPlay: AppleNotificationSetting.notSupported,
          criticalAlert: AppleNotificationSetting.notSupported,
          lockScreen: AppleNotificationSetting.enabled,
          notificationCenter: AppleNotificationSetting.enabled,
          providesAppNotificationSettings:
              AppleNotificationSetting.notSupported,
          showPreviews: AppleShowPreviewSetting.always,
          sound: AppleNotificationSetting.enabled,
          timeSensitive: AppleNotificationSetting.notSupported,
        ),
      );
      when(
        () => messaging.setForegroundNotificationPresentationOptions(
          alert: any(named: 'alert'),
          badge: any(named: 'badge'),
          sound: any(named: 'sound'),
        ),
      ).thenAnswer((_) async {});
      when(() => messaging.getToken()).thenAnswer((_) async => 'token-1');
      when(() => messaging.subscribeToTopic(dawexaDefaultTopic))
          .thenAnswer((_) async {});
      when(() => messaging.onTokenRefresh)
          .thenAnswer((_) => tokenRefreshController.stream);

      final service1 = NotificationService(
        prefs,
        messaging: messaging,
        localNotifications: localPlugin,
      );
      final status1 = await service1.initialize();
      expect(status1, NotificationPermissionStatus.granted);
      verify(() => messaging.subscribeToTopic('dawexa_all')).called(1);
      await service1.dispose();

      // Re-initializing with same token must NOT re-subscribe unnecessarily
      final service2 = NotificationService(
        prefs,
        messaging: messaging,
        localNotifications: localPlugin,
      );
      await service2.initialize();
      verifyNever(() => messaging.subscribeToTopic('dawexa_all'));

      // Token refresh must re-subscribe to dawexa_all
      tokenRefreshController.add('token-2');
      await Future<void>.delayed(Duration.zero);
      verify(() => messaging.subscribeToTopic('dawexa_all')).called(1);

      await tokenRefreshController.close();
      await service2.dispose();
    });
  });
}
