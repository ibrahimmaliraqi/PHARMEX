import 'package:pharmex/domain/entities/app_update_entities.dart';

abstract class AppUpdateRepository {
  Future<AppUpdatePolicy?> fetchRemotePolicy({
    required String platform,
    required String currentVersion,
  });
}
