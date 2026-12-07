import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:cryptography/cryptography.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pharmex/core/constants/app_constants.dart';
import 'package:uuid/uuid.dart';

class DeviceCredentials {
  const DeviceCredentials({
    required this.deviceId,
    required this.publicKeyBase64,
    required this.fingerprintHash,
    required this.deviceName,
    required this.platform,
    required this.osVersion,
    required this.appVersion,
    this.deviceToken,
  });

  final String deviceId;
  final String publicKeyBase64;
  final String fingerprintHash;
  final String deviceName;
  final String platform;
  final String osVersion;
  final String appVersion;
  final String? deviceToken;
}

class DeviceIdentityService {
  DeviceIdentityService(this._secureStorage);

  final FlutterSecureStorage _secureStorage;
  final Ed25519 _ed25519 = Ed25519();

  Future<DeviceCredentials> getOrCreateDeviceCredentials() async {
    String? deviceId = await _secureStorage.read(
      key: AppConstants.secureDeviceIdKey,
    );
    String? privSeedB64 = await _secureStorage.read(
      key: AppConstants.secureDevicePrivKey,
    );
    String? pubB64 = await _secureStorage.read(
      key: AppConstants.secureDevicePubKey,
    );
    final deviceToken = await _secureStorage.read(
      key: AppConstants.secureDeviceTokenKey,
    );

    if (deviceId == null || deviceId.length < 8) {
      deviceId = const Uuid().v4();
      await _secureStorage.write(
        key: AppConstants.secureDeviceIdKey,
        value: deviceId,
      );
    }

    if (privSeedB64 == null || pubB64 == null) {
      final keyPair = await _ed25519.newKeyPair();
      final seedBytes = await keyPair.extractPrivateKeyBytes();
      final pubKey = await keyPair.extractPublicKey();
      privSeedB64 = base64Encode(seedBytes);
      pubB64 = base64Encode(pubKey.bytes);
      await _secureStorage.write(
        key: AppConstants.secureDevicePrivKey,
        value: privSeedB64,
      );
      await _secureStorage.write(
        key: AppConstants.secureDevicePubKey,
        value: pubB64,
      );
    }

    final metadata = await _collectPlatformMetadata();
    return DeviceCredentials(
      deviceId: deviceId,
      publicKeyBase64: pubB64,
      fingerprintHash: metadata.fingerprintHash,
      deviceName: metadata.deviceName,
      platform: metadata.platform,
      osVersion: metadata.osVersion,
      appVersion: metadata.appVersion,
      deviceToken: deviceToken,
    );
  }

  Future<void> saveServerDeviceToken(String token) async {
    await _secureStorage.write(
      key: AppConstants.secureDeviceTokenKey,
      value: token,
    );
  }

  Future<void> clearServerDeviceToken() async {
    await _secureStorage.delete(key: AppConstants.secureDeviceTokenKey);
  }

  Future<String> signChallenge({
    required String challenge,
    required String userId,
    required String deviceId,
  }) async {
    final privSeedB64 = await _secureStorage.read(
      key: AppConstants.secureDevicePrivKey,
    );
    final pubB64 = await _secureStorage.read(
      key: AppConstants.secureDevicePubKey,
    );
    if (privSeedB64 == null || pubB64 == null) {
      throw StateError('Device signing keypair not initialized');
    }

    final seedBytes = base64Decode(privSeedB64);
    final pubBytes = base64Decode(pubB64);
    final keyPair = SimpleKeyPairData(
      seedBytes,
      publicKey: SimplePublicKey(pubBytes, type: KeyPairType.ed25519),
      type: KeyPairType.ed25519,
    );

    final message = utf8.encode('$challenge|$userId|$deviceId');
    final signature = await _ed25519.sign(message, keyPair: keyPair);
    return base64Encode(signature.bytes);
  }

  Future<({
    String deviceName,
    String platform,
    String osVersion,
    String appVersion,
    String fingerprintHash,
  })> _collectPlatformMetadata() async {
    String deviceName = 'PHARMEX Device';
    String platform = kIsWeb ? 'web' : defaultTargetPlatform.name;
    String osVersion = '';
    String rawFingerprint = platform;

    try {
      final deviceInfo = DeviceInfoPlugin();
      if (kIsWeb) {
        final web = await deviceInfo.webBrowserInfo;
        deviceName = '${web.browserName.name} Web';
        osVersion = web.platform ?? 'web';
        rawFingerprint =
            'web|${web.browserName.name}|${web.platform}|${web.userAgent}|${web.hardwareConcurrency}';
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        final android = await deviceInfo.androidInfo;
        deviceName = '${android.manufacturer} ${android.model}'.trim();
        osVersion = 'Android ${android.version.release}';
        rawFingerprint =
            'android|${android.id}|${android.brand}|${android.device}|${android.hardware}|${android.model}';
      } else if (defaultTargetPlatform == TargetPlatform.windows) {
        final win = await deviceInfo.windowsInfo;
        deviceName = win.computerName;
        osVersion = 'Windows ${win.majorVersion}.${win.minorVersion}';
        rawFingerprint =
            'windows|${win.deviceId}|${win.computerName}|${win.numberOfCores}';
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        final ios = await deviceInfo.iosInfo;
        deviceName = ios.name;
        osVersion = '${ios.systemName} ${ios.systemVersion}';
        rawFingerprint =
            'ios|${ios.identifierForVendor}|${ios.utsname.machine}';
      }
    } catch (_) {
      // Fallback safely on unsupported environments/tests
    }

    String appVersion = '1.0.0';
    try {
      final pkg = await PackageInfo.fromPlatform();
      appVersion = '${pkg.version}+${pkg.buildNumber}';
    } catch (_) {}

    final fingerprintHash =
        sha256.convert(utf8.encode(rawFingerprint)).toString();

    return (
      deviceName: deviceName,
      platform: platform,
      osVersion: osVersion,
      appVersion: appVersion,
      fingerprintHash: fingerprintHash,
    );
  }
}
