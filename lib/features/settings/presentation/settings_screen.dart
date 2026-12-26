import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/app.dart';
import '../../../app/localization/app_localizations.dart';
import '../../../core/di/service_locator.dart';
import '../../archive/data/archive_repository.dart';
import '../../app_lock/data/app_lock_service.dart';
import '../../backup/data/backup_service.dart';
import '../../../core/navigation/start_tab_service.dart';
import 'package:daftari/core/domain/ledger_type.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _appLockService = AppLockService();
  final _backupService = BackupService();

  bool _appLockEnabled = false;
  bool _changingAppLock = false;
  int _lockDelaySeconds = 0;
  int _archiveBatchCount = 0;
  bool _loading = true;
  StartTabPreference _startTab = StartTabPreference.lastUsed;
  String _storeName = '';

  @override
  void initState() {
    super.initState();
    _loadPreferences();
    _loadArchiveBatchCount();
  }

  Future<void> _loadArchiveBatchCount() async {
    try {
      final count = await getIt<ArchiveRepository>().batchCount(
        ledgerType: LedgerType.payable,
      );
      if (mounted) setState(() => _archiveBatchCount = count);
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'Daftari archive settings',
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.archiveLoadFailed),
        ),
      );
    }
  }

  Future<void> _openArchive() async {
    await context.push<void>('/settings/archive');
    if (mounted) _loadArchiveBatchCount();
  }

  Future<void> _loadPreferences() async {
    final enabled = await _appLockService.isEnabled();
    final delay = await _appLockService.lockDelaySeconds();
    final startTab = await StartTabService.getPreference();
    final preferences = await SharedPreferences.getInstance();
    final storeName = preferences.getString('store_name') ?? '';
    if (!mounted) return;
    setState(() {
      _appLockEnabled = enabled;
      _lockDelaySeconds = delay;
      _startTab = startTab;
      _storeName = storeName;
      _loading = false;
    });
  }

  Future<void> _setLanguage(String languageCode) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('language_code', languageCode);
    DaftariApp.localeNotifier.value = Locale(languageCode);
  }

  Future<void> _setTheme(ThemeMode mode) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('theme_mode', switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    });
    DaftariApp.themeModeNotifier.value = mode;
  }

  Future<bool> _authenticateForLockChange(AppLocalizations l10n) async {
    try {
      return await _appLockService.authenticateDevice(
        reason: l10n.confirmDeviceAuthentication,
      );
    } on LocalAuthException catch (error, stackTrace) {
      if (error.code == LocalAuthExceptionCode.userCanceled ||
          error.code == LocalAuthExceptionCode.systemCanceled ||
          error.code == LocalAuthExceptionCode.timeout) {
        return false;
      }
      if (error.code == LocalAuthExceptionCode.noCredentialsSet) {
        _showAppLockMessage(l10n.deviceLockRequired);
      } else {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            library: 'Daftari app lock settings',
          ),
        );
        _showAppLockMessage(l10n.deviceAuthenticationFailed);
      }
      return false;
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'Daftari app lock settings',
        ),
      );
      _showAppLockMessage(l10n.deviceAuthenticationFailed);
      return false;
    }
  }

  void _showAppLockMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleAppLock(bool enabled, AppLocalizations l10n) async {
    if (_changingAppLock) return;
    setState(() => _changingAppLock = true);
    try {
      if (!await _authenticateForLockChange(l10n)) return;
      if (enabled) {
        await _appLockService.enable(delaySeconds: _lockDelaySeconds);
      } else {
        await _appLockService.disable();
      }
      if (mounted) setState(() => _appLockEnabled = enabled);
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'Daftari app lock settings',
        ),
      );
      _showAppLockMessage(l10n.appLockUpdateFailed);
    } finally {
      if (mounted) setState(() => _changingAppLock = false);
    }
  }

  Future<void> _setLockDelay(int seconds) async {
    await _appLockService.setDelay(seconds);
    if (!mounted) return;
    setState(() => _lockDelaySeconds = seconds);
  }

  Future<void> _backup(AppLocalizations l10n) async {
    try {
      await _backupService.createBackup();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.backupSuccess)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.backupFailed)));
    }
  }

  Future<void> _restore(AppLocalizations l10n) async {
    try {
      await _backupService.restoreBackup();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.restoreSuccess)));
    } catch (error) {
      if (!mounted) return;
      final message = error is BackupFormatException
          ? switch (error.reason) {
              BackupFailureReason.invalidFormat => l10n.restoreInvalid,
              BackupFailureReason.unsupportedSchema => l10n.restoreUnsupported,
              BackupFailureReason.recoveryRequired =>
                l10n.restoreRecoveryRequired,
              _ => l10n.restoreFailed,
            }
          : l10n.restoreFailed;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = DaftariApp.localeNotifier.value;
    final themeMode = DaftariApp.themeModeNotifier.value;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        title: Text(l10n.language),
                        trailing: DropdownButton<Locale>(
                          value: locale,
                          underline: const SizedBox.shrink(),
                          items: [
                            DropdownMenuItem(
                              value: const Locale('ar'),
                              child: Text(
                                l10n.localeName == 'ar' ? 'العربية' : 'Arabic',
                              ),
                            ),
                            DropdownMenuItem(
                              value: const Locale('en'),
                              child: Text(
                                l10n.localeName == 'ar'
                                    ? 'الإنجليزية'
                                    : 'English',
                              ),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              _setLanguage(value.languageCode);
                            }
                          },
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        title: Text(l10n.startTab),
                        trailing: DropdownButton<StartTabPreference>(
                          value: _startTab,
                          underline: const SizedBox.shrink(),
                          items: [
                            DropdownMenuItem(
                              value: StartTabPreference.merchants,
                              child: Text(l10n.startTabMerchants),
                            ),
                            DropdownMenuItem(
                              value: StartTabPreference.customers,
                              child: Text(l10n.startTabCustomers),
                            ),
                            DropdownMenuItem(
                              value: StartTabPreference.lastUsed,
                              child: Text(l10n.startTabLastUsed),
                            ),
                          ],
                          onChanged: (value) async {
                            if (value == null) return;
                            await StartTabService.setPreference(value);
                            if (!mounted) return;
                            setState(() => _startTab = value);
                          },
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        title: Text(l10n.storeName),
                        subtitle: TextField(
                          controller: TextEditingController(text: _storeName),
                          maxLength: 60,
                          onChanged: (value) async {
                            final preferences =
                                await SharedPreferences.getInstance();
                            await preferences.setString('store_name', value);
                            if (mounted) setState(() => _storeName = value);
                          },
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        title: Text(l10n.theme),
                        trailing: DropdownButton<ThemeMode>(
                          value: themeMode,
                          underline: const SizedBox.shrink(),
                          items: [
                            DropdownMenuItem(
                              value: ThemeMode.system,
                              child: Text(l10n.systemTheme),
                            ),
                            DropdownMenuItem(
                              value: ThemeMode.light,
                              child: Text(l10n.lightTheme),
                            ),
                            DropdownMenuItem(
                              value: ThemeMode.dark,
                              child: Text(l10n.darkTheme),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) _setTheme(value);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.archive_outlined),
                    title: Text(l10n.archive),
                    trailing: _archiveBatchCount == 0
                        ? const Icon(Icons.chevron_right)
                        : Badge(
                            label: Text('$_archiveBatchCount'),
                            child: const Icon(Icons.archive_outlined),
                          ),
                    onTap: _openArchive,
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: Text(l10n.appLock),
                        subtitle: Text(l10n.appLockDescription),
                        value: _appLockEnabled,
                        onChanged: _changingAppLock
                            ? null
                            : (value) => _toggleAppLock(value, l10n),
                      ),
                      if (_appLockEnabled) ...[
                        const Divider(height: 1),
                        ListTile(
                          title: Text(l10n.lockDelay),
                          trailing: DropdownButton<int>(
                            value: _lockDelaySeconds,
                            underline: const SizedBox.shrink(),
                            items: [
                              DropdownMenuItem(
                                value: 0,
                                child: Text(l10n.lockImmediately),
                              ),
                              DropdownMenuItem(
                                value: 30,
                                child: Text(l10n.lockAfter30Seconds),
                              ),
                              DropdownMenuItem(
                                value: 300,
                                child: Text(l10n.lockAfter5Minutes),
                              ),
                            ],
                            onChanged: (value) {
                              if (value != null) _setLockDelay(value);
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.backup_outlined),
                        title: Text(l10n.backup),
                        onTap: () => _backup(l10n),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.restore_outlined),
                        title: Text(l10n.restore),
                        onTap: () => _restore(l10n),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.menu_book_outlined),
                    title: Text(l10n.onboardingGuide),
                    onTap: () => context.push<void>('/onboarding?replay=true'),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: Text(l10n.appInfo),
                    subtitle: Text('${l10n.version}: 1.0.0+1'),
                  ),
                ),
              ],
            ),
    );
  }
}
