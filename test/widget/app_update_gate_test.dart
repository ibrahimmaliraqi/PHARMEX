import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pharmex/core/theme/app_theme.dart';
import 'package:pharmex/domain/entities/app_update_entities.dart';
import 'package:pharmex/domain/repositories/app_update_repository.dart';
import 'package:pharmex/domain/repositories/auth_repository.dart';
import 'package:pharmex/domain/repositories/pharmacy_repository.dart';
import 'package:pharmex/domain/repositories/subscription_repository.dart';
import 'package:pharmex/l10n/app_localizations.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/update/cubit/app_update_cubit.dart';
import 'package:pharmex/presentation/update/widgets/app_update_gate.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAppUpdateRepository extends Mock implements AppUpdateRepository {}

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockPharmacyRepository extends Mock implements PharmacyRepository {}

class _MockSubscriptionRepository extends Mock
    implements SubscriptionRepository {}

AuthCubit _buildAuthCubit(SharedPreferences prefs) {
  final authRepo = _MockAuthRepository();
  when(() => authRepo.onPasswordRecovery)
      .thenAnswer((_) => const Stream.empty());
  return AuthCubit(
    authRepo,
    _MockPharmacyRepository(),
    _MockSubscriptionRepository(),
    prefs,
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
      'AppUpdateGate renders Arabic RTL Force Update with only Update Now button',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final authCubit = _buildAuthCubit(prefs);
    final updateRepo = _MockAppUpdateRepository();

    when(
      () => updateRepo.fetchRemotePolicy(
        platform: any(named: 'platform'),
        currentVersion: any(named: 'currentVersion'),
      ),
    ).thenAnswer(
      (_) async => const AppUpdatePolicy(
        enabled: true,
        latestVersion: '2.0.0',
        minimumSupportedVersion: '2.0.0',
        forceUpdate: true,
        updateUrl: 'https://pharmex.app/pharmex-2.0.0.apk',
        releaseNotesAr: 'تحديث أمني مهم لنقطة البيع.',
        releaseNotesEn: 'Critical POS security update.',
      ),
    );

    final updateCubit = AppUpdateCubit(
      updateRepo,
      prefs,
      installedVersionProvider: () async => '1.0.0',
      platformOverride: 'android',
    );
    await updateCubit.checkForUpdates();

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(value: authCubit),
          BlocProvider<AppUpdateCubit>.value(value: updateCubit),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: AppTheme.light('ar'),
          home: const AppUpdateGate(
            child: Scaffold(body: Center(child: Text('Home'))),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('تحديث إجباري مطلوب'), findsOneWidget);
    expect(find.text('تحديث أمني مهم لنقطة البيع.'), findsOneWidget);
    expect(find.text('تحديث الآن'), findsOneWidget);
    expect(find.text('لاحقاً'), findsNothing);

    await updateCubit.close();
    await authCubit.close();
  });

  testWidgets(
      'AppUpdateGate renders English LTR Optional Update and dismisses on Later',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final authCubit = _buildAuthCubit(prefs);
    final updateRepo = _MockAppUpdateRepository();

    when(
      () => updateRepo.fetchRemotePolicy(
        platform: any(named: 'platform'),
        currentVersion: any(named: 'currentVersion'),
      ),
    ).thenAnswer(
      (_) async => const AppUpdatePolicy(
        enabled: true,
        latestVersion: '1.1.0',
        minimumSupportedVersion: '1.0.0',
        forceUpdate: false,
        updateUrl: 'https://pharmex.app/pharmex-1.1.0.apk',
        releaseNotesEn: 'Faster barcode scanner and reports.',
      ),
    );

    final updateCubit = AppUpdateCubit(
      updateRepo,
      prefs,
      installedVersionProvider: () async => '1.0.0',
      platformOverride: 'android',
    );
    await updateCubit.checkForUpdates();

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(value: authCubit),
          BlocProvider<AppUpdateCubit>.value(value: updateCubit),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: AppTheme.light('en'),
          home: const AppUpdateGate(
            child: Scaffold(body: Center(child: Text('Home'))),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Update Available'), findsOneWidget);
    expect(find.text('Faster barcode scanner and reports.'), findsOneWidget);
    expect(find.text('Update Now'), findsOneWidget);
    expect(find.text('Later'), findsOneWidget);

    await tester.tap(find.text('Later'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Update Available'), findsNothing);

    await updateCubit.close();
    await authCubit.close();
  });
}
