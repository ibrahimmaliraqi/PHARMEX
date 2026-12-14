import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmex/core/security/device_identity_service.dart';

class InMemorySecureStorage extends FlutterSecureStorage {
  final Map<String, String> _store = {};

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    return _store[key];
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      _store.remove(key);
    } else {
      _store[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _store.remove(key);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('returns consistent Stable Device ID across calls and simulated reinstalls',
      () async {
    const hardwareStableId = 'android-secure-id-9f8e7d6c';

    final storageBeforeReinstall = InMemorySecureStorage();
    final service1 = DeviceIdentityService(
      storageBeforeReinstall,
      stableIdProvider: () async => hardwareStableId,
    );

    final creds1 = await service1.getDeviceCredentials();
    final creds2 = await service1.getDeviceCredentials();

    expect(creds1.deviceId, hardwareStableId);
    expect(creds2.deviceId, hardwareStableId);

    // Simulated uninstall & reinstall: fresh empty FlutterSecureStorage
    final storageAfterReinstall = InMemorySecureStorage();
    final service2 = DeviceIdentityService(
      storageAfterReinstall,
      stableIdProvider: () async => hardwareStableId,
    );

    final credsAfterReinstall = await service2.getDeviceCredentials();
    expect(credsAfterReinstall.deviceId, hardwareStableId);
  });

  test('falls back to persisted UUID when stableIdProvider is unavailable',
      () async {
    final storage = InMemorySecureStorage();
    final service = DeviceIdentityService(
      storage,
      stableIdProvider: () async => throw Exception('Unsupported platform'),
    );

    final creds1 = await service.getDeviceCredentials();
    final creds2 = await service.getDeviceCredentials();

    expect(creds1.deviceId.length, greaterThanOrEqualTo(16));
    expect(creds1.deviceId, creds2.deviceId);
  });
}
