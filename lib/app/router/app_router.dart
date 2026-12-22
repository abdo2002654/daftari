import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/app_motion.dart';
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
        path: '/',
        name: 'dashboard',
        pageBuilder: (context, state) => AppMotion.fadeThroughPage(
          context: context,
          state: state,
          child: const DashboardScreen(),
        ),
      ),
      GoRoute(
        path: '/merchants',
        name: 'merchants',
        pageBuilder: (context, state) => AppMotion.fadeThroughPage(
          context: context,
          state: state,
          child: const MerchantsScreen(),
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
          return DebtFormScreen(merchantId: merchantId);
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
          return DebtFormScreen(debtId: debtId, merchantId: merchantId);
        },
      ),
      GoRoute(
        path: '/payments/new',
        name: 'new-payment',
        builder: (context, state) {
          final merchantId = int.tryParse(
            state.uri.queryParameters['merchantId'] ?? '',
          );
          return PaymentFormScreen(merchantId: merchantId);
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
          return PaymentFormScreen(
            paymentId: paymentId,
            merchantId: merchantId,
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
}
