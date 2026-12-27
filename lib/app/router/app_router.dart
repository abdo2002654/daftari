import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/app_motion.dart';
import '../../core/navigation/start_tab_service.dart';
import '../../core/domain/ledger_type.dart';
import '../../core/di/service_locator.dart';
import '../localization/app_localizations.dart';
import '../../features/stats/presentation/stats_screen.dart';
import '../../features/archive/presentation/archive_batch_screen.dart';
import '../../features/archive/presentation/archive_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/debts/presentation/debt_form_screen.dart';
import '../../features/merchants/presentation/merchant_balances_screen.dart';
import '../../features/payments/presentation/payment_form_screen.dart';
import '../../features/payments/presentation/payments_history_screen.dart';
import '../../features/merchants/presentation/merchants_screen.dart';
import '../../features/merchants/presentation/merchant_detail_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/transactions/presentation/transaction_detail_screen.dart';
import '../../features/debts/data/debt_repository.dart';
import '../../features/payments/data/payment_repository.dart';
import '../../features/merchants/data/merchant_repository.dart';

abstract final class AppRouter {
  static final ValueNotifier<bool> onboardingDone = ValueNotifier(true);

  static final router = GoRouter(
    refreshListenable: onboardingDone,
    redirect: (context, state) {
      final path = state.uri.path;
      final isReplay = state.uri.queryParameters['replay'] == 'true';
      if (!onboardingDone.value && path != '/onboarding') {
        return '/onboarding';
      }
      if (onboardingDone.value && path == '/onboarding' && !isReplay) {
        return '/';
      }
      return null;
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            _LedgerShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                name: 'payable-dashboard',
                pageBuilder: (context, state) => AppMotion.fadeThroughPage(
                  context: context,
                  state: state,
                  child: const DashboardScreen(ledgerType: LedgerType.payable),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/customers',
                name: 'receivable-dashboard',
                pageBuilder: (context, state) => AppMotion.fadeThroughPage(
                  context: context,
                  state: state,
                  child: const DashboardScreen(
                    ledgerType: LedgerType.receivable,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        pageBuilder: (context, state) => AppMotion.fadePage(
          context: context,
          state: state,
          child: OnboardingScreen(
            replay: state.uri.queryParameters['replay'] == 'true',
          ),
        ),
      ),
      GoRoute(
        path: '/merchants',
        name: 'merchants',
        pageBuilder: (context, state) => AppMotion.fadeThroughPage(
          context: context,
          state: state,
          child: MerchantsScreen(
            ledgerType:
                LedgerType.tryFromDatabaseName(
                  state.uri.queryParameters['ledger'],
                ) ??
                LedgerType.payable,
          ),
        ),
      ),
      GoRoute(
        path: '/debts',
        name: 'outstanding-debts',
        pageBuilder: (context, state) => AppMotion.fadeThroughPage(
          context: context,
          state: state,
          child: const MerchantBalancesScreen(type: MerchantBalanceType.due),
        ),
      ),
      GoRoute(
        path: '/payments',
        name: 'merchants-owing',
        pageBuilder: (context, state) => AppMotion.fadeThroughPage(
          context: context,
          state: state,
          child: const MerchantBalancesScreen(type: MerchantBalanceType.credit),
        ),
      ),
      GoRoute(
        path: '/payments/history',
        name: 'payments-history',
        pageBuilder: (context, state) => AppMotion.fadeThroughPage(
          context: context,
          state: state,
          child: const PaymentsHistoryScreen(),
        ),
      ),
      GoRoute(
        path: '/merchants/:merchantId',
        name: 'merchant-detail',
        pageBuilder: (context, state) {
          final merchantId = int.parse(state.pathParameters['merchantId']!);
          return AppMotion.fadeThroughPage(
            context: context,
            state: state,
            child: MerchantDetailScreen(merchantId: merchantId),
          );
        },
      ),
      GoRoute(
        path: '/transactions/:type/:transactionId',
        name: 'transaction-detail',
        builder: (context, state) {
          final type = state.pathParameters['type']!;
          if (type != 'debt' && type != 'payment') {
            throw FormatException('Unknown transaction type: $type');
          }
          return TransactionDetailScreen(
            transactionId: int.parse(state.pathParameters['transactionId']!),
            isDebt: type == 'debt',
          );
        },
      ),
      GoRoute(
        path: '/debts/new',
        name: 'new-debt',
        builder: (context, state) {
          final merchantId = int.tryParse(
            state.uri.queryParameters['merchantId'] ?? '',
          );
          final ledgerName = state.uri.queryParameters['ledger'];
          return _LedgerResolvedForm(
            resolve: () => _resolveDebtFormLedger(
              merchantId: merchantId,
              ledgerName: ledgerName,
            ),
            builder: (ledgerType) =>
                DebtFormScreen(merchantId: merchantId, ledgerType: ledgerType),
          );
        },
      ),
      GoRoute(
        path: '/debts/:debtId/edit',
        name: 'edit-debt',
        builder: (context, state) {
          final debtId = int.parse(state.pathParameters['debtId']!);
          final merchantId = int.tryParse(
            state.uri.queryParameters['merchantId'] ?? '',
          );
          return _LedgerResolvedForm(
            resolve: () =>
                _resolveDebtFormLedger(debtId: debtId, merchantId: merchantId),
            builder: (ledgerType) => DebtFormScreen(
              debtId: debtId,
              merchantId: merchantId,
              ledgerType: ledgerType,
            ),
          );
        },
      ),
      GoRoute(
        path: '/payments/new',
        name: 'new-payment',
        builder: (context, state) {
          final merchantId = int.tryParse(
            state.uri.queryParameters['merchantId'] ?? '',
          );
          final ledgerName = state.uri.queryParameters['ledger'];
          return _LedgerResolvedForm(
            resolve: () => _resolvePaymentFormLedger(
              merchantId: merchantId,
              ledgerName: ledgerName,
            ),
            builder: (ledgerType) => PaymentFormScreen(
              merchantId: merchantId,
              ledgerType: ledgerType,
            ),
          );
        },
      ),
      GoRoute(
        path: '/payments/:paymentId/edit',
        name: 'edit-payment',
        builder: (context, state) {
          final paymentId = int.parse(state.pathParameters['paymentId']!);
          final merchantId = int.tryParse(
            state.uri.queryParameters['merchantId'] ?? '',
          );
          return _LedgerResolvedForm(
            resolve: () => _resolvePaymentFormLedger(
              paymentId: paymentId,
              merchantId: merchantId,
            ),
            builder: (ledgerType) => PaymentFormScreen(
              paymentId: paymentId,
              merchantId: merchantId,
              ledgerType: ledgerType,
            ),
          );
        },
      ),
      GoRoute(
        path: '/settings',
        name: 'settings',
        pageBuilder: (context, state) => AppMotion.fadeThroughPage(
          context: context,
          state: state,
          child: const SettingsScreen(),
        ),
      ),
      GoRoute(
        path: '/stats',
        name: 'stats',
        pageBuilder: (context, state) => AppMotion.fadeThroughPage(
          context: context,
          state: state,
          child: const StatsScreen(),
        ),
      ),
      GoRoute(
        path: '/settings/archive',
        name: 'archive',
        pageBuilder: (context, state) => AppMotion.fadeThroughPage(
          context: context,
          state: state,
          child: const ArchiveScreen(),
        ),
      ),
      GoRoute(
        path: '/settings/archive/:batchId',
        name: 'archive-batch',
        pageBuilder: (context, state) => AppMotion.fadeThroughPage(
          context: context,
          state: state,
          child: ArchiveBatchScreen(
            batchId: int.parse(state.pathParameters['batchId']!),
          ),
        ),
      ),
    ],
  );

  static Future<void> setInitialLocationForPreference({
    bool force = false,
  }) async {
    final initialIndex = await StartTabService.initialTabIndex();
    if (!force && router.routeInformationProvider.value.uri.path != '/') {
      return;
    }
    if (initialIndex == 1) {
      router.go('/customers');
    } else {
      router.go('/');
    }
  }
}

Future<LedgerType?> _resolveDebtFormLedger({
  int? debtId,
  int? merchantId,
  String? ledgerName,
}) async {
  if (debtId != null) {
    final debt = await getIt<DebtRepository>().getByIdAcrossLedgers(debtId);
    if (debt == null) return null;
    merchantId = debt.merchantId;
  }
  if (merchantId != null) {
    final merchant = await getIt<MerchantRepository>().getById(merchantId);
    return LedgerType.tryFromDatabaseName(merchant?.ledgerType);
  }
  return LedgerType.tryFromDatabaseName(ledgerName);
}

Future<LedgerType?> _resolvePaymentFormLedger({
  int? paymentId,
  int? merchantId,
  String? ledgerName,
}) async {
  if (paymentId != null) {
    final payment = await getIt<PaymentRepository>().getByIdAcrossLedgers(
      paymentId,
    );
    if (payment == null) return null;
    merchantId = payment.merchantId;
  }
  if (merchantId != null) {
    final merchant = await getIt<MerchantRepository>().getById(merchantId);
    return LedgerType.tryFromDatabaseName(merchant?.ledgerType);
  }
  return LedgerType.tryFromDatabaseName(ledgerName);
}

class _LedgerResolvedForm extends StatefulWidget {
  const _LedgerResolvedForm({required this.resolve, required this.builder});

  final Future<LedgerType?> Function() resolve;
  final Widget Function(LedgerType ledgerType) builder;

  @override
  State<_LedgerResolvedForm> createState() => _LedgerResolvedFormState();
}

class _LedgerResolvedFormState extends State<_LedgerResolvedForm> {
  late final Future<LedgerType?> _ledger;

  @override
  void initState() {
    super.initState();
    _ledger = widget.resolve();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return FutureBuilder<LedgerType?>(
      future: _ledger,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final ledgerType = snapshot.data;
        if (snapshot.hasError || ledgerType == null) {
          return Scaffold(body: Center(child: Text(l10n.recordsLoadFailed)));
        }
        return widget.builder(ledgerType);
      },
    );
  }
}

class _LedgerShell extends StatelessWidget {
  const _LedgerShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return PopScope(
      canPop: navigationShell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && navigationShell.currentIndex == 1) {
          navigationShell.goBranch(0);
          StartTabService.saveLastUsedTab(0);
        }
      },
      child: Scaffold(
        body: navigationShell,
        bottomNavigationBar: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: (index) {
            StartTabService.saveLastUsedTab(index);
            navigationShell.goBranch(
              index,
              initialLocation: index == navigationShell.currentIndex,
            );
          },
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.store_outlined),
              label: l10n.merchants,
            ),
            NavigationDestination(
              icon: const Icon(Icons.people_outline),
              label: l10n.customers,
            ),
          ],
        ),
      ),
    );
  }
}
