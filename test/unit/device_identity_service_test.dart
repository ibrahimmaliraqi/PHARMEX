import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmex/core/security/device_identity_service.dart';

class InMemorySecureStorage extends FlutterSecureStorage {
  final Map<String, String> _store = {};

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    return _store[key];
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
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
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _store.remove(key);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('DeviceIdentityService generates persistent Ed25519 keypair and signs verifiable challenges',
      () async {
    final storage = InMemorySecureStorage();
    final service = DeviceIdentityService(storage);

    final creds1 = await service.getOrCreateDeviceCredentials();
    final creds2 = await service.getOrCreateDeviceCredentials();

    expect(creds1.deviceId.length, greaterThanOrEqualTo(32));
    expect(creds1.deviceId, creds2.deviceId);
    expect(creds1.publicKeyBase64, creds2.publicKeyBase64);
    expect(creds1.fingerprintHash.length, 64);

    await service.saveServerDeviceToken('server_tok_abc');
    final creds3 = await service.getOrCreateDeviceCredentials();
    expect(creds3.deviceToken, 'server_tok_abc');

    const challenge = 'random-challenge-999';
    const userId = 'user-123';
    final sigB64 = await service.signChallenge(
      challenge: challenge,
      userId: userId,
      deviceId: creds1.deviceId,
    );

    final ed25519 = Ed25519();
    final pubBytes = base64Decode(creds1.publicKeyBase64);
    final sigBytes = base64Decode(sigB64);
    final verified = await ed25519.verify(
      utf8.encode('$challenge|$userId|${creds1.deviceId}'),
      signature: Signature(
        sigBytes,
        publicKey: SimplePublicKey(pubBytes, type: KeyPairType.ed25519),
      ),
    );
    expect(verified, isTrue);

    final forged = await ed25519.verify(
      utf8.encode('tampered|$userId|${creds1.deviceId}'),
      signature: Signature(
        sigBytes,
        publicKey: SimplePublicKey(pubBytes, type: KeyPairType.ed25519),
      ),
    );
    expect(forged, isFalse);
  });
}
