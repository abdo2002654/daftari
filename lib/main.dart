import 'package:flutter/widgets.dart';

import 'app/app.dart';
import 'core/di/service_locator.dart';
import 'features/backup/data/backup_service.dart';
import 'features/app_lock/data/app_lock_service.dart';
import 'features/onboarding/data/onboarding_service.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final cache = await getTemporaryDirectory();
    final shareDirectory = Directory(p.join(cache.path, 'share'));
    if (await shareDirectory.exists()) {
      await shareDirectory.delete(recursive: true);
    }
  } catch (_) {}
  var restoreRecoveryRequired = false;
  final onboardingDone = await OnboardingService().isDone();
  final appLockEnabled = await AppLockService().isEnabled();
  try {
    await BackupService().recoverInterruptedRestore();
    setupServiceLocator();
  } catch (error, stackTrace) {
    debugPrint('Restore recovery failed during startup: $error\n$stackTrace');
    restoreRecoveryRequired = true;
  }
  runApp(
    DaftariApp(
      initialRestoreRecoveryRequired: restoreRecoveryRequired,
      initialAppLocked: appLockEnabled,
      initialOnboardingDone: onboardingDone,
    ),
  );
}
