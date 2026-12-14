import 'package:pharmex/domain/entities/app_update_entities.dart';
import 'package:pharmex/domain/repositories/app_update_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AppUpdateRepositoryImpl implements AppUpdateRepository {
  AppUpdateRepositoryImpl(this._client);

  final SupabaseClient _client;

  @override
  Future<AppUpdatePolicy?> fetchRemotePolicy({
    required String platform,
    required String currentVersion,
  }) async {
    try {
      final res = await _client.functions.invoke(
        'app-update-check',
        body: {
          'platform': platform,
          'currentVersion': currentVersion,
        },
      );
      final data = res.data;
      if (data is Map<String, dynamic> && data['error'] == null) {
        return AppUpdatePolicy(
          enabled: data['enabled'] == true,
          latestVersion: data['latestVersion']?.toString() ?? '1.0.0',
          minimumSupportedVersion:
              data['minimumSupportedVersion']?.toString() ?? '1.0.0',
          forceUpdate: data['forceUpdate'] == true,
          updateUrl: data['updateUrl']?.toString() ?? '',
          releaseNotesAr: data['releaseNotesAr']?.toString() ?? '',
          releaseNotesEn: data['releaseNotesEn']?.toString() ?? '',
          optionalPromptIntervalHours:
              (data['optionalPromptIntervalHours'] as num?)?.toInt() ?? 24,
        );
      }
    } catch (_) {
      // Fall back to direct read-only table query if Edge Function fails
    }

    try {
      final rows = await _client
          .from('app_update_configs')
          .select()
          .inFilter('platform', [platform, 'all']);

      final list = List<Map<String, dynamic>>.from(rows);
      if (list.isEmpty) return null;

      final selected = list.firstWhere(
        (r) => r['platform'] == platform,
        orElse: () => list.firstWhere(
          (r) => r['platform'] == 'all',
          orElse: () => list.first,
        ),
      );

      return AppUpdatePolicy(
        enabled: selected['enabled'] == true,
        latestVersion: selected['latest_version']?.toString() ?? '1.0.0',
        minimumSupportedVersion:
            selected['minimum_supported_version']?.toString() ?? '1.0.0',
        forceUpdate: selected['force_update'] == true,
        updateUrl: selected['update_url']?.toString() ?? '',
        releaseNotesAr: selected['release_notes_ar']?.toString() ?? '',
        releaseNotesEn: selected['release_notes_en']?.toString() ?? '',
        optionalPromptIntervalHours:
            (selected['optional_prompt_interval_hours'] as num?)?.toInt() ?? 24,
      );
    } catch (_) {
      // Never block app usage on network or server fetch failure.
      return null;
    }
  }
}
