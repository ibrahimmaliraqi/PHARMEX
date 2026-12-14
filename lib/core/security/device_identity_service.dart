import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pharmex/core/constants/app_constants.dart';
import 'package:stable_device_id/stable_device_id.dart';
import 'package:uuid/uuid.dart';

typedef StableIdProvider = Future<String> Function();

class DeviceCredentials {
  const DeviceCredentials({
    required this.deviceId,
    required this.deviceName,
    required this.platform,
    required this.osVersion,
    required this.appVersion,
  });

  final String deviceId;
  final String deviceName;
  final String platform;
  final String osVersion;
  final String appVersion;
}

class DeviceIdentityService {
  DeviceIdentityService(
    this._secureStorage, {
    StableIdProvider? stableIdProvider,
  }) : _stableIdProvider = stableIdProvider;

  final FlutterSecureStorage _secureStorage;
  final StableIdProvider? _stableIdProvider;

  Future<DeviceCredentials> getDeviceCredentials() async {
    final deviceId = await getStableDeviceId();
    final metadata = await _collectPlatformMetadata();

    return DeviceCredentials(
      deviceId: deviceId,
      deviceName: metadata.deviceName,
      platform: metadata.platform,
      osVersion: metadata.osVersion,
      appVersion: metadata.appVersion,
    );
  }

  Future<String> getStableDeviceId() async {
    if (_stableIdProvider != null) {
      try {
        final provided = (await _stableIdProvider()).trim();
        if (provided.length >= 4) {
          return provided;
        }
      } catch (_) {
        // Fall through to persisted fallback ID
      }
    }

    // Use stable_device_id on Android (ANDROID_ID) and iOS (Keychain UUID).
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      try {
        final nativeId = (await StableDeviceId.getId()).trim();
        if (nativeId.length >= 4) {
          return nativeId;
        }
      } on MissingPluginException {
        // Fallback cleanly in headless unit/widget test environments
      } on PlatformException {
        // Fallback if native provider is unavailable
      }
    }

    // Desktop / Web / test environment deterministic fallback
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
      try {
        final win = await DeviceInfoPlugin().windowsInfo;
        final winId = win.deviceId.trim();
        if (winId.length >= 4) {
          return winId;
        }
      } catch (_) {}
    }

    String? storedId = await _secureStorage.read(
      key: AppConstants.secureDeviceIdKey,
    );
    if (storedId == null || storedId.trim().length < 4) {
      storedId = const Uuid().v4();
      await _secureStorage.write(
        key: AppConstants.secureDeviceIdKey,
        value: storedId,
      );
    }
    return storedId.trim();
  }

  Future<({
    String deviceName,
    String platform,
    String osVersion,
    String appVersion,
  })> _collectPlatformMetadata() async {
    String deviceName = 'PHARMEX Device';
    final String platform = kIsWeb ? 'web' : defaultTargetPlatform.name;
    String osVersion = '';

    try {
      final deviceInfo = DeviceInfoPlugin();
      if (kIsWeb) {
        final web = await deviceInfo.webBrowserInfo;
        deviceName = '${web.browserName.name} Web';
        osVersion = web.platform ?? 'web';
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        final android = await deviceInfo.androidInfo;
        deviceName = '${android.manufacturer} ${android.model}'.trim();
        osVersion = 'Android ${android.version.release}';
      } else if (defaultTargetPlatform == TargetPlatform.windows) {
        final win = await deviceInfo.windowsInfo;
        deviceName = win.computerName;
        osVersion = 'Windows ${win.majorVersion}.${win.minorVersion}';
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        final ios = await deviceInfo.iosInfo;
        deviceName = ios.name;
        osVersion = '${ios.systemName} ${ios.systemVersion}';
      }
    } catch (_) {
      // Safe fallback on unsupported platforms/tests
    }

    String appVersion = '1.0.0';
    try {
      final pkg = await PackageInfo.fromPlatform();
      appVersion = '${pkg.version}+${pkg.buildNumber}';
    } catch (_) {}

    return (
      deviceName: deviceName,
      platform: platform,
      osVersion: osVersion,
      appVersion: appVersion,
    );
  }
}
