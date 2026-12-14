import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pharmex/core/utils/version_comparator.dart';
import 'package:pharmex/domain/entities/app_update_entities.dart';
import 'package:pharmex/domain/repositories/app_update_repository.dart';
import 'package:pharmex/presentation/update/cubit/app_update_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockAppUpdateRepository extends Mock implements AppUpdateRepository {}

void main() {
  late MockAppUpdateRepository repo;
  late SharedPreferences prefs;
  late DateTime fakeNow;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    repo = MockAppUpdateRepository();
    fakeNow = DateTime.utc(2026, 12, 14, 12, 0);
  });

  AppUpdateCubit buildCubit({
    String installedVersion = '1.0.0',
    Future<bool> Function(Uri)? urlLauncher,
  }) {
    return AppUpdateCubit(
      repo,
      prefs,
      installedVersionProvider: () async => installedVersion,
      urlLauncher: urlLauncher,
      platformOverride: 'android',
      nowProvider: () => fakeNow,
    );
  }

  group('VersionComparator', () {
    test('compares semantic versions numerically rather than lexicographically',
        () {
      expect(VersionComparator.compare('1.0.2', '1.0.10'), -1);
      expect(VersionComparator.compare('1.10.0', '1.2.0'), 1);
      expect(VersionComparator.compare('v1.2.3+5', '1.2.3'), 0);
      expect(VersionComparator.compare('2.0', '1.9.9'), 1);
    });

    test('validates update URLs strictly', () {
      expect(
        VersionComparator.isValidUpdateUrl('https://pharmex.app/download.apk'),
        isTrue,
      );
      expect(VersionComparator.isValidUpdateUrl(''), isFalse);
      expect(VersionComparator.isValidUpdateUrl('not-a-url'), isFalse);
      expect(VersionComparator.isValidUpdateUrl('javascript:alert(1)'), isFalse);
    });
  });

  group('AppUpdateCubit', () {
    test('Scenario 1: no update available when installed equals latest',
        () async {
      when(
        () => repo.fetchRemotePolicy(
          platform: 'android',
          currentVersion: '1.0.0',
        ),
      ).thenAnswer(
        (_) async => const AppUpdatePolicy(
          enabled: true,
          latestVersion: '1.0.0',
          minimumSupportedVersion: '1.0.0',
          forceUpdate: false,
          updateUrl: 'https://pharmex.app/app.apk',
        ),
      );

      final cubit = buildCubit(installedVersion: '1.0.0');
      await cubit.checkForUpdates();

      expect(cubit.state.status, AppUpdateStatus.upToDate);
      expect(cubit.state.showPrompt, isFalse);
      await cubit.close();
    });

    test('Scenario 2: optional update shows prompt, respects Later snooze, and re-prompts after interval',
        () async {
      when(
        () => repo.fetchRemotePolicy(
          platform: 'android',
          currentVersion: '1.0.0',
        ),
      ).thenAnswer(
        (_) async => const AppUpdatePolicy(
          enabled: true,
          latestVersion: '1.1.0',
          minimumSupportedVersion: '1.0.0',
          forceUpdate: false,
          updateUrl: 'https://pharmex.app/app-1.1.0.apk',
          releaseNotesAr: 'ميزات جديدة',
          releaseNotesEn: 'New features',
          optionalPromptIntervalHours: 24,
        ),
      );

      final cubit = buildCubit(installedVersion: '1.0.0');
      await cubit.checkForUpdates();

      expect(cubit.state.status, AppUpdateStatus.optionalUpdate);
      expect(cubit.state.showPrompt, isTrue);

      await cubit.dismissOptionalUpdate();
      expect(cubit.state.showPrompt, isFalse);

      // Within 24h snooze: should not annoy user again
      fakeNow = fakeNow.add(const Duration(hours: 12));
      await cubit.checkForUpdates();
      expect(cubit.state.showPrompt, isFalse);

      // After 24h snooze: should prompt again
      fakeNow = fakeNow.add(const Duration(hours: 13));
      await cubit.checkForUpdates();
      expect(cubit.state.status, AppUpdateStatus.optionalUpdate);
      expect(cubit.state.showPrompt, isTrue);

      await cubit.close();
    });

    test('Scenario 3: force update cannot be dismissed and opens update URL',
        () async {
      Uri? launchedUri;
      when(
        () => repo.fetchRemotePolicy(
          platform: 'android',
          currentVersion: '1.0.0',
        ),
      ).thenAnswer(
        (_) async => const AppUpdatePolicy(
          enabled: true,
          latestVersion: '1.2.0',
          minimumSupportedVersion: '1.0.0',
          forceUpdate: true,
          updateUrl: 'https://pharmex.app/app-1.2.0.apk',
        ),
      );

      final cubit = buildCubit(
        installedVersion: '1.0.0',
        urlLauncher: (uri) async {
          launchedUri = uri;
          return true;
        },
      );
      await cubit.checkForUpdates();

      expect(cubit.state.status, AppUpdateStatus.forceUpdate);
      expect(cubit.state.showPrompt, isTrue);

      // Attempting to dismiss force update must have no effect
      await cubit.dismissOptionalUpdate();
      expect(cubit.state.status, AppUpdateStatus.forceUpdate);
      expect(cubit.state.showPrompt, isTrue);

      await cubit.openUpdateUrl();
      expect(launchedUri.toString(), 'https://pharmex.app/app-1.2.0.apk');
      expect(cubit.state.launchFailed, isFalse);

      await cubit.close();
    });

    test('Scenario 4: installed version below minimumSupportedVersion triggers forceUpdate even if forceUpdate flag is false',
        () async {
      when(
        () => repo.fetchRemotePolicy(
          platform: 'android',
          currentVersion: '1.0.0',
        ),
      ).thenAnswer(
        (_) async => const AppUpdatePolicy(
          enabled: true,
          latestVersion: '1.5.0',
          minimumSupportedVersion: '1.2.0',
          forceUpdate: false,
          updateUrl: 'https://pharmex.app/app-1.5.0.apk',
        ),
      );

      final cubit = buildCubit(installedVersion: '1.0.0');
      await cubit.checkForUpdates();

      expect(cubit.state.status, AppUpdateStatus.forceUpdate);
      expect(cubit.state.showPrompt, isTrue);
      await cubit.close();
    });

    test('Scenario 5: Supabase fetch failure never blocks the app', () async {
      when(
        () => repo.fetchRemotePolicy(
          platform: 'android',
          currentVersion: '1.0.0',
        ),
      ).thenAnswer((_) async => null);

      final cubit = buildCubit(installedVersion: '1.0.0');
      await cubit.checkForUpdates();

      expect(cubit.state.status, AppUpdateStatus.upToDate);
      expect(cubit.state.showPrompt, isFalse);
      await cubit.close();
    });

    test('Scenario 6: invalid updateUrl does not trigger update prompt',
        () async {
      when(
        () => repo.fetchRemotePolicy(
          platform: 'android',
          currentVersion: '1.0.0',
        ),
      ).thenAnswer(
        (_) async => const AppUpdatePolicy(
          enabled: true,
          latestVersion: '2.0.0',
          minimumSupportedVersion: '2.0.0',
          forceUpdate: true,
          updateUrl: 'invalid-url',
        ),
      );

      final cubit = buildCubit(installedVersion: '1.0.0');
      await cubit.checkForUpdates();

      expect(cubit.state.status, AppUpdateStatus.upToDate);
      expect(cubit.state.showPrompt, isFalse);
      await cubit.close();
    });

    test('Scenario 7: changing server config dynamically updates prompt behavior without app update',
        () async {
      when(
        () => repo.fetchRemotePolicy(
          platform: 'android',
          currentVersion: '1.0.0',
        ),
      ).thenAnswer(
        (_) async => const AppUpdatePolicy(
          enabled: false,
          latestVersion: '1.1.0',
          minimumSupportedVersion: '1.0.0',
          forceUpdate: false,
          updateUrl: 'https://pharmex.app/app-1.1.0.apk',
        ),
      );

      final cubit = buildCubit(installedVersion: '1.0.0');
      await cubit.checkForUpdates();
      expect(cubit.state.showPrompt, isFalse);

      // Server enables optional update
      when(
        () => repo.fetchRemotePolicy(
          platform: 'android',
          currentVersion: '1.0.0',
        ),
      ).thenAnswer(
        (_) async => const AppUpdatePolicy(
          enabled: true,
          latestVersion: '1.1.0',
          minimumSupportedVersion: '1.0.0',
          forceUpdate: false,
          updateUrl: 'https://pharmex.app/app-1.1.0.apk',
        ),
      );
      await cubit.checkForUpdates();
      expect(cubit.state.status, AppUpdateStatus.optionalUpdate);
      expect(cubit.state.showPrompt, isTrue);

      // Server escalates to force update
      when(
        () => repo.fetchRemotePolicy(
          platform: 'android',
          currentVersion: '1.0.0',
        ),
      ).thenAnswer(
        (_) async => const AppUpdatePolicy(
          enabled: true,
          latestVersion: '1.1.0',
          minimumSupportedVersion: '1.1.0',
          forceUpdate: true,
          updateUrl: 'https://pharmex.app/app-1.1.0.apk',
        ),
      );
      await cubit.checkForUpdates();
      expect(cubit.state.status, AppUpdateStatus.forceUpdate);
      expect(cubit.state.showPrompt, isTrue);

      await cubit.close();
    });
  });
}
