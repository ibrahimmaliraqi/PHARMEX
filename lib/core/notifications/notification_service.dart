import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:pharmex/domain/entities/notification_entities.dart';
import 'package:pharmex/firebase_options.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String dawexaDefaultTopic = 'dawexa_all';
const String dawexaChannelId = 'dawexa_notifications';
const String dawexaChannelName = 'DAWEXA Notifications';
const String dawexaChannelDescription =
    'Important notifications and alerts from DAWEXA.';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
}

class NotificationService {
  NotificationService(
    this._prefs, {
    FirebaseMessaging? messaging,
    FlutterLocalNotificationsPlugin? localNotifications,
  }) : _messagingOverride = messaging,
       _localNotificationsOverride = localNotifications;

  static const _prefSubscribedKey = 'fcm_topic_subscribed_dawexa_all';
  static const _prefTokenKey = 'fcm_last_subscribed_token';

  final SharedPreferences _prefs;
  final FirebaseMessaging? _messagingOverride;
  final FlutterLocalNotificationsPlugin? _localNotificationsOverride;

  final _tapController = StreamController<NotificationPayload>.broadcast();
  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onOpenedAppSub;
  StreamSubscription<String>? _onTokenRefreshSub;

  bool _initialized = false;
  NotificationPermissionStatus _lastStatus =
      NotificationPermissionStatus.denied;

  bool get isPlatformSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  FirebaseMessaging get _messaging =>
      _messagingOverride ?? FirebaseMessaging.instance;

  FlutterLocalNotificationsPlugin get _localNotifications =>
      _localNotificationsOverride ?? FlutterLocalNotificationsPlugin();

  Stream<NotificationPayload> get onNotificationTap => _tapController.stream;

  Future<NotificationPermissionStatus> initialize() async {
    if (!isPlatformSupported) {
      return NotificationPermissionStatus.unsupported;
    }
    if (_initialized) {
      return _lastStatus;
    }

    await _initLocalNotifications();
    _lastStatus = await _requestPermissions();

    if (_lastStatus == NotificationPermissionStatus.granted) {
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
      await _subscribeToTopicIfNeeded();
    }

    _onTokenRefreshSub = _messaging.onTokenRefresh.listen((newToken) async {
      await _prefs.setBool(_prefSubscribedKey, false);
      await _subscribeToTopicIfNeeded(tokenOverride: newToken);
    });

    _onMessageSub = FirebaseMessaging.onMessage.listen(
      _showForegroundNotification,
    );

    _onOpenedAppSub = FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _tapController.add(_payloadFromRemoteMessage(message));
    });

    _initialized = true;
    return _lastStatus;
  }

  Future<NotificationPayload?> getInitialNotification() async {
    if (!isPlatformSupported) return null;

    try {
      final initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) {
        return _payloadFromRemoteMessage(initialMessage);
      }

      final launchDetails = await _localNotifications
          .getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        final payload = launchDetails?.notificationResponse?.payload;
        return NotificationPayload.tryParseJson(payload);
      }
    } catch (_) {}
    return null;
  }

  Future<void> _initLocalNotifications() async {
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/launcher_icon',
    );
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    await _localNotifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        final parsed = NotificationPayload.tryParseJson(response.payload);
        if (parsed != null) {
          _tapController.add(parsed);
        }
      },
    );

    if (defaultTargetPlatform == TargetPlatform.android) {
      const channel = AndroidNotificationChannel(
        dawexaChannelId,
        dawexaChannelName,
        description: dawexaChannelDescription,
        importance: Importance.high,
      );
      await _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(channel);
    }
  }

  Future<NotificationPermissionStatus> _requestPermissions() async {
    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _localNotifications
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final androidGranted = await androidPlugin
            ?.requestNotificationsPermission();
        if (androidGranted == false) {
          return NotificationPermissionStatus.denied;
        }
      }

      final allowed =
          settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
      return allowed
          ? NotificationPermissionStatus.granted
          : NotificationPermissionStatus.denied;
    } catch (_) {
      return NotificationPermissionStatus.denied;
    }
  }

  Future<void> _subscribeToTopicIfNeeded({String? tokenOverride}) async {
    try {
      final token = tokenOverride ?? await _messaging.getToken();
      if (token == null || token.isEmpty) return;

      final alreadySubscribed = _prefs.getBool(_prefSubscribedKey) ?? false;
      final lastToken = _prefs.getString(_prefTokenKey);

      if (alreadySubscribed && lastToken == token) {
        return;
      }

      await _messaging.subscribeToTopic(dawexaDefaultTopic);
      await _prefs.setBool(_prefSubscribedKey, true);
      await _prefs.setString(_prefTokenKey, token);
    } catch (_) {
      // Do not crash app if FCM token/topic subscription fails temporarily.
    }
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final payload = _payloadFromRemoteMessage(message);
    final title = payload.title.isNotEmpty ? payload.title : 'DAWEXA';
    final body = payload.body;
    if (body.isEmpty && payload.title.isEmpty) return;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        dawexaChannelId,
        dawexaChannelName,
        channelDescription: dawexaChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/launcher_icon',
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    await _localNotifications.show(
      id: message.hashCode & 0x7fffffff,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload.toJsonString(),
    );
  }

  NotificationPayload _payloadFromRemoteMessage(RemoteMessage message) {
    return NotificationPayload.fromMap(
      message.data,
      messageId: message.messageId,
      fallbackTitle: message.notification?.title,
      fallbackBody: message.notification?.body,
    );
  }

  Future<void> dispose() async {
    await _onMessageSub?.cancel();
    await _onOpenedAppSub?.cancel();
    await _onTokenRefreshSub?.cancel();
    await _tapController.close();
  }
}
