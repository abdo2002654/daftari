import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_localizations.dart';
import '../../../app/router/app_router.dart';
import '../../../core/utils/app_motion.dart';
import '../../../core/navigation/start_tab_service.dart';
import '../data/onboarding_service.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.replay = false});

  final bool replay;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _pageCount = 5;

  final _pageController = PageController();
  final _onboardingService = OnboardingService();
  int _pageIndex = 0;
  bool _saving = false;
  String _ledgerChoice = 'both';

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _showPage(int page) async {
    final duration = AppMotion.duration(context, AppMotion.entranceDuration);
    if (duration == Duration.zero) {
      _pageController.jumpToPage(page);
      return;
    }
    await _pageController.animateToPage(
      page,
      duration: duration,
      curve: AppMotion.curve,
    );
  }

  Future<void> _complete() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await StartTabService.setOnboardingChoice(_ledgerChoice);
      if (!widget.replay) {
        await _onboardingService.markDone();
        AppRouter.onboardingDone.value = true;
      }
      if (!mounted) return;
      if (widget.replay) {
        context.pop<void>();
      } else {
        await AppRouter.setInitialLocationForPreference(force: true);
      }
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'Daftari onboarding',
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.onboardingSaveFailed),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _handleSystemBack(bool didPop) {
    if (!didPop && _pageIndex > 0) {
      _showPage(_pageIndex - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final pages = [
      (
        title: l10n.onboardingWelcomeTitle,
        description: l10n.onboardingWelcomeDescription,
        illustration: 'assets/illustrations/onboarding_welcome.svg',
      ),
      (
        title: l10n.onboardingLedgerTitle,
        description: l10n.onboardingLedgerDescription,
        illustration: 'assets/illustrations/onboarding_ledger.svg',
      ),
      (
        title: l10n.onboardingChoiceTitle,
        description: l10n.onboardingChoiceDescription,
        illustration: '',
      ),
      (
        title: l10n.onboardingOfflineTitle,
        description: l10n.onboardingOfflineDescription,
        illustration: 'assets/illustrations/onboarding_offline.svg',
      ),
      (
        title: l10n.onboardingBackupTitle,
        description: l10n.onboardingBackupDescription,
        illustration: 'assets/illustrations/onboarding_backup.svg',
      ),
    ];
    final isLastPage = _pageIndex == _pageCount - 1;

    return PopScope(
      canPop: _pageIndex == 0,
      onPopInvokedWithResult: (didPop, _) => _handleSystemBack(didPop),
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              SizedBox(
                height: 56,
                child: Row(
                  children: [
                    const SizedBox(width: 24),
                    const Spacer(),
                    if (!isLastPage)
                      TextButton(
                        onPressed: _saving ? null : _complete,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        child: Text(l10n.onboardingSkip),
                      )
                    else
                      const SizedBox(width: 48, height: 48),
                    const SizedBox(width: 16),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: pages.length,
                  onPageChanged: (index) => setState(() => _pageIndex = index),
                  itemBuilder: (context, index) {
                    final page = pages[index];
                    if (index == 2) {
                      return _LedgerChoicePage(
                        selected: _ledgerChoice,
                        onChanged: (value) =>
                            setState(() => _ledgerChoice = value),
                      );
                    }
                    return _OnboardingPage(
                      title: page.title,
                      description: page.description,
                      illustration: page.illustration,
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(24, 8, 24, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        _pageCount,
                        (index) => AnimatedContainer(
                          duration: AppMotion.duration(
                            context,
                            AppMotion.switchDuration,
                          ),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: index == _pageIndex ? 20 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: index == _pageIndex
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.onSurfaceVariant
                                      .withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        if (_pageIndex > 0)
                          Expanded(
                            child: TextButton.icon(
                              onPressed: _saving
                                  ? null
                                  : () => _showPage(_pageIndex - 1),
                              style: TextButton.styleFrom(
                                minimumSize: const Size(48, 48),
                              ),
                              icon: const Icon(Icons.arrow_back),
                              label: Text(
                                l10n.onboardingPrevious,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          )
                        else
                          const Expanded(child: SizedBox(height: 48)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _saving
                                ? null
                                : isLastPage
                                ? _complete
                                : () => _showPage(_pageIndex + 1),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(48, 48),
                            ),
                            icon: const Icon(Icons.arrow_forward),
                            label: Text(
                              isLastPage
                                  ? l10n.onboardingStart
                                  : l10n.onboardingNext,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.title,
    required this.description,
    required this.illustration,
  });

  final String title;
  final String description;
  final String illustration;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final illustrationHeight = (constraints.maxHeight * 0.44)
            .clamp(140.0, 240.0)
            .toDouble();
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SvgPicture.asset(
                    illustration,
                    height: illustrationHeight,
                    fit: BoxFit.contain,
                    semanticsLabel: title,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    description,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LedgerChoicePage extends StatelessWidget {
  const _LedgerChoicePage({required this.selected, required this.onChanged});

  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
      child: Column(
        children: [
          Text(
            l10n.onboardingChoiceTitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          Text(l10n.onboardingChoiceDescription, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          for (final choice in [
            ('merchants', l10n.onboardingChoiceMerchants),
            ('customers', l10n.onboardingChoiceCustomers),
            ('both', l10n.onboardingChoiceBoth),
          ])
            RadioListTile<String>(
              value: choice.$1,
              groupValue: selected,
              onChanged: (value) => onChanged(value!),
              title: Text(choice.$2),
            ),
        ],
      ),
    );
  }
}
