import 'package:equatable/equatable.dart';

enum AppUpdateStatus {
  upToDate,
  optionalUpdate,
  forceUpdate,
}

class AppUpdatePolicy extends Equatable {
  const AppUpdatePolicy({
    required this.enabled,
    required this.latestVersion,
    required this.minimumSupportedVersion,
    required this.forceUpdate,
    required this.updateUrl,
    this.releaseNotesAr = '',
    this.releaseNotesEn = '',
    this.optionalPromptIntervalHours = 24,
  });

  final bool enabled;
  final String latestVersion;
  final String minimumSupportedVersion;
  final bool forceUpdate;
  final String updateUrl;
  final String releaseNotesAr;
  final String releaseNotesEn;
  final int optionalPromptIntervalHours;

  String localizedNotes(String languageCode) {
    if (languageCode == 'ar') {
      return releaseNotesAr.trim().isNotEmpty
          ? releaseNotesAr.trim()
          : releaseNotesEn.trim();
    }
    return releaseNotesEn.trim().isNotEmpty
        ? releaseNotesEn.trim()
        : releaseNotesAr.trim();
  }

  @override
  List<Object?> get props => [
        enabled,
        latestVersion,
        minimumSupportedVersion,
        forceUpdate,
        updateUrl,
        releaseNotesAr,
        releaseNotesEn,
        optionalPromptIntervalHours,
      ];
}
