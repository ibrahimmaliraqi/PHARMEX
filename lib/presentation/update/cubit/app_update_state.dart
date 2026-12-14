import 'package:equatable/equatable.dart';
import 'package:pharmex/domain/entities/app_update_entities.dart';

class AppUpdateState extends Equatable {
  const AppUpdateState({
    this.status = AppUpdateStatus.upToDate,
    this.isChecking = false,
    this.showPrompt = false,
    this.installedVersion = '1.0.0',
    this.policy,
    this.launchFailed = false,
  });

  final AppUpdateStatus status;
  final bool isChecking;
  final bool showPrompt;
  final String installedVersion;
  final AppUpdatePolicy? policy;
  final bool launchFailed;

  bool get isForceUpdate =>
      status == AppUpdateStatus.forceUpdate && showPrompt;

  bool get isOptionalUpdate =>
      status == AppUpdateStatus.optionalUpdate && showPrompt;

  AppUpdateState copyWith({
    AppUpdateStatus? status,
    bool? isChecking,
    bool? showPrompt,
    String? installedVersion,
    AppUpdatePolicy? policy,
    bool clearPolicy = false,
    bool? launchFailed,
  }) {
    return AppUpdateState(
      status: status ?? this.status,
      isChecking: isChecking ?? this.isChecking,
      showPrompt: showPrompt ?? this.showPrompt,
      installedVersion: installedVersion ?? this.installedVersion,
      policy: clearPolicy ? null : (policy ?? this.policy),
      launchFailed: launchFailed ?? this.launchFailed,
    );
  }

  @override
  List<Object?> get props => [
        status,
        isChecking,
        showPrompt,
        installedVersion,
        policy,
        launchFailed,
      ];
}
