import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';

import '../../../app/localization/app_localizations.dart';
import '../data/app_lock_service.dart';

class AppLockScreen extends StatefulWidget {
  const AppLockScreen({super.key, required this.onUnlocked});

  final VoidCallback onUnlocked;

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  final _service = AppLockService();
  var _authenticating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _authenticate();
    });
  }

  Future<void> _authenticate() async {
    if (_authenticating) return;
    setState(() => _authenticating = true);
    final l10n = AppLocalizations.of(context)!;
    try {
      if (await _service.authenticateDevice(reason: l10n.unlockDaftari)) {
        widget.onUnlocked();
      } else if (mounted) {
        _showAuthenticationError(l10n.deviceAuthenticationFailed);
      }
    } on LocalAuthException catch (error, stackTrace) {
      if (error.code == LocalAuthExceptionCode.userCanceled ||
          error.code == LocalAuthExceptionCode.systemCanceled ||
          error.code == LocalAuthExceptionCode.timeout) {
        return;
      }
      if (error.code == LocalAuthExceptionCode.noCredentialsSet) {
        _showAuthenticationError(l10n.deviceLockRequired);
      } else {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            library: 'Daftari app lock',
          ),
        );
        _showAuthenticationError(l10n.deviceAuthenticationFailed);
      }
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'Daftari app lock',
        ),
      );
      _showAuthenticationError(l10n.deviceAuthenticationFailed);
    } finally {
      if (mounted) setState(() => _authenticating = false);
    }
  }

  void _showAuthenticationError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_outline, size: 52),
                  const SizedBox(height: 16),
                  Text(
                    l10n.unlockDaftari,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.deviceAuthenticationPrompt,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _authenticating ? null : _authenticate,
                    icon: _authenticating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.fingerprint),
                    label: Text(l10n.authenticateWithDevice),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
