import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pharmex/core/utils/version_comparator.dart';
import 'package:pharmex/domain/entities/app_update_entities.dart';
import 'package:pharmex/domain/repositories/app_update_repository.dart';
import 'package:pharmex/presentation/update/cubit/app_update_state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

typedef InstalledVersionProvider = Future<String> Function();
typedef UpdateUrlLauncher = Future<bool> Function(Uri uri);

class AppUpdateCubit extends Cubit<AppUpdateState> {
  AppUpdateCubit(
    this._repository,
    this._prefs, {
    InstalledVersionProvider? installedVersionProvider,
    UpdateUrlLauncher? urlLauncher,
    String? platformOverride,
    DateTime Function()? nowProvider,
  })  : _installedVersionProvider = installedVersionProvider,
        _urlLauncher = urlLauncher,
        _platformOverride = platformOverride,
        _nowProvider = nowProvider ?? DateTime.now,
        super(const AppUpdateState());

  static const _prefDismissedVersionKey = 'app_update_dismissed_version';
  static const _prefDismissedAtKey = 'app_update_dismissed_at';

  final AppUpdateRepository _repository;
  final SharedPreferences _prefs;
  final InstalledVersionProvider? _installedVersionProvider;
  final UpdateUrlLauncher? _urlLauncher;
  final String? _platformOverride;
  final DateTime Function() _nowProvider;

  Future<void> checkForUpdates({bool ignoreSnooze = false}) async {
    if (state.isChecking) return;
    emit(state.copyWith(isChecking: true, launchFailed: false));

    final installedVersion = await _getInstalledVersion();
    final platform = _resolvePlatform();

    final policy = await _repository.fetchRemotePolicy(
      platform: platform,
      currentVersion: installedVersion,
    );

    if (policy == null || !policy.enabled) {
      emit(
        state.copyWith(
          isChecking: false,
          status: AppUpdateStatus.upToDate,
          showPrompt: false,
          installedVersion: installedVersion,
          policy: policy,
        ),
      );
      return;
    }

    if (!VersionComparator.isValidUpdateUrl(policy.updateUrl)) {
      emit(
        state.copyWith(
          isChecking: false,
          status: AppUpdateStatus.upToDate,
          showPrompt: false,
          installedVersion: installedVersion,
          policy: policy,
        ),
      );
      return;
    }

    final isBelowMinimum =
        VersionComparator.compare(
          installedVersion,
          policy.minimumSupportedVersion,
        ) <
        0;
    final isBelowLatest =
        VersionComparator.compare(installedVersion, policy.latestVersion) < 0;

    if (isBelowMinimum || (isBelowLatest && policy.forceUpdate)) {
      emit(
        state.copyWith(
          isChecking: false,
          status: AppUpdateStatus.forceUpdate,
          showPrompt: true,
          installedVersion: installedVersion,
          policy: policy,
        ),
      );
      return;
    }

    if (isBelowLatest) {
      final shouldShow = ignoreSnooze || _shouldShowOptionalPrompt(policy);
      emit(
        state.copyWith(
          isChecking: false,
          status: shouldShow
              ? AppUpdateStatus.optionalUpdate
              : AppUpdateStatus.upToDate,
          showPrompt: shouldShow,
          installedVersion: installedVersion,
          policy: policy,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        isChecking: false,
        status: AppUpdateStatus.upToDate,
        showPrompt: false,
        installedVersion: installedVersion,
        policy: policy,
      ),
    );
  }

  Future<void> dismissOptionalUpdate() async {
    if (state.status != AppUpdateStatus.optionalUpdate) {
      // Force updates can never be dismissed.
      return;
    }
    final latestVersion = state.policy?.latestVersion;
    if (latestVersion != null && latestVersion.isNotEmpty) {
      await _prefs.setString(_prefDismissedVersionKey, latestVersion);
      await _prefs.setString(
        _prefDismissedAtKey,
        _nowProvider().toUtc().toIso8601String(),
      );
    }
    emit(state.copyWith(showPrompt: false, status: AppUpdateStatus.upToDate));
  }

  Future<void> openUpdateUrl() async {
    final rawUrl = state.policy?.updateUrl ?? '';
    if (!VersionComparator.isValidUpdateUrl(rawUrl)) {
      emit(state.copyWith(launchFailed: true));
      return;
    }
    final uri = Uri.parse(rawUrl.trim());
    try {
      final launched = _urlLauncher != null
          ? await _urlLauncher(uri)
          : await launchUrl(uri, mode: LaunchMode.externalApplication);
      emit(state.copyWith(launchFailed: !launched));
    } catch (_) {
      emit(state.copyWith(launchFailed: true));
    }
  }

  void clearLaunchError() {
    if (state.launchFailed) {
      emit(state.copyWith(launchFailed: false));
    }
  }

  bool _shouldShowOptionalPrompt(AppUpdatePolicy policy) {
    final dismissedVersion = _prefs.getString(_prefDismissedVersionKey);
    if (dismissedVersion != policy.latestVersion) {
      return true;
    }

    if (policy.optionalPromptIntervalHours <= 0) {
      return true;
    }

    final dismissedAtRaw = _prefs.getString(_prefDismissedAtKey);
    final dismissedAt = dismissedAtRaw != null
        ? DateTime.tryParse(dismissedAtRaw)
        : null;
    if (dismissedAt == null) {
      return true;
    }

    final elapsedHours =
        _nowProvider().toUtc().difference(dismissedAt.toUtc()).inHours;
    return elapsedHours >= policy.optionalPromptIntervalHours;
  }

  Future<String> _getInstalledVersion() async {
    if (_installedVersionProvider != null) {
      try {
        final v = (await _installedVersionProvider()).trim();
        if (v.isNotEmpty) return v;
      } catch (_) {}
    }
    try {
      final info = await PackageInfo.fromPlatform();
      if (info.version.trim().isNotEmpty) {
        return info.version.trim();
      }
    } catch (_) {}
    return '1.0.0';
  }

  String _resolvePlatform() {
    if (_platformOverride != null) return _platformOverride;
    if (kIsWeb) return 'web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.iOS:
        return 'ios';
      case TargetPlatform.windows:
        return 'windows';
      default:
        return 'all';
    }
  }
}
