import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_state.dart';
import 'package:bokrah_retailer/app/features/sync/domain/entities/sync_conflict.dart';
import 'package:bokrah_retailer/app/features/sync/domain/entities/sync_operation.dart';
import 'package:bokrah_retailer/app/features/sync/presentation/cubits/sync_cubit.dart';
import 'package:bokrah_retailer/app/features/sync/presentation/cubits/sync_state.dart';
import 'package:bokrah_retailer/app/features/sync/presentation/pages/sync_status_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSyncCubit extends Cubit<SyncState> implements SyncCubit {
  int syncNowCalls = 0;
  int retryFailedCalls = 0;
  bool? lastAutoSyncValue;
  String? resolvedOperationId;
  ConflictResolutionStrategy? resolvedStrategy;

  _FakeSyncCubit(super.initialState);

  @override
  Future<void> syncNow({
    ConflictResolutionStrategy defaultConflictStrategy =
        ConflictResolutionStrategy.manual,
  }) async {
    syncNowCalls++;
  }

  @override
  Future<void> retryFailed() async {
    retryFailedCalls++;
  }

  @override
  Future<void> resolveConflict(
    String operationId,
    ConflictResolutionStrategy strategy,
  ) async {
    resolvedOperationId = operationId;
    resolvedStrategy = strategy;
  }

  @override
  void setAutoSync(bool enabled) {
    lastAutoSyncValue = enabled;
    emit(state.copyWith(autoSyncEnabled: enabled));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Widget _wrap({
  required SyncCubit syncCubit,
  required Widget child,
  String languageCode = 'en',
  BkThemeMode themeMode = BkThemeMode.light,
}) {
  final isArabic = languageCode == 'ar';
  final theme = switch (themeMode) {
    BkThemeMode.dark => BkTheme.dark(arabic: isArabic),
    BkThemeMode.highContrast => BkTheme.highContrast(arabic: isArabic),
    BkThemeMode.light => BkTheme.light(arabic: isArabic),
  };

  return BlocProvider<SyncCubit>.value(
    value: syncCubit,
    child: MaterialApp(
      locale: Locale(languageCode),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: theme.copyWith(splashFactory: InkRipple.splashFactory),
      home: Directionality(
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: child,
      ),
    ),
  );
}

void main() {
  testWidgets(
    'renders Fluent SyncStatusPage in English LTR, triggers Sync Now and toggles Auto-Sync',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final cubit = _FakeSyncCubit(
        SyncState(
          activeStoreId: 1,
          phase: SyncPhase.synced,
          lastSyncedAt: DateTime(2026, 12, 13, 8, 30),
          autoSyncEnabled: true,
        ),
      );
      addTearDown(cubit.close);

      await tester.pumpWidget(
        _wrap(syncCubit: cubit, child: const SyncStatusPage()),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text('Store Synchronization'), findsOneWidget);
      expect(find.text('Current Sync Status'), findsOneWidget);
      expect(find.text('Background Auto-Sync'), findsOneWidget);
      expect(find.text('All caught up'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('sync_now_button')));
      expect(cubit.syncNowCalls, 1);

      await tester.tap(find.byKey(const ValueKey('sync_auto_sync_switch')));
      await tester.pump();
      expect(cubit.lastAutoSyncValue, isFalse);
      expect(cubit.state.autoSyncEnabled, isFalse);
    },
  );

  testWidgets(
    'displays conflicts, failed queue, and resolves strategies in Arabic RTL and High Contrast',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final now = DateTime(2026, 12, 13, 9, 0);
      final cubit = _FakeSyncCubit(
        SyncState(
          activeStoreId: 1,
          phase: SyncPhase.conflict,
          lastError: 'Network timeout while syncing batch',
          conflicts: [
            SyncConflict(
              operationId: 'op-conflict-1',
              storeId: 1,
              entityType: SyncEntityType.item,
              localEntityId: 42,
              localPayload: const {'name': 'Local Name', 'price': 15},
              serverPayload: const {'name': 'Server Name', 'price': 15},
              detectedAt: now,
              reason: 'Version mismatch on server',
            ),
          ],
          pendingOperations: [
            SyncOperation(
              id: 'op-fail-1',
              idempotencyKey: 'k1',
              storeId: 1,
              entityType: SyncEntityType.category,
              operationType: SyncOperationType.update,
              localEntityId: 10,
              payload: const {},
              createdAt: now,
              updatedAt: now,
              status: SyncOperationStatus.failed,
              lastError: 'Server returned 503',
            ),
          ],
        ),
      );
      addTearDown(cubit.close);

      await tester.pumpWidget(
        _wrap(
          syncCubit: cubit,
          languageCode: 'ar',
          themeMode: BkThemeMode.highContrast,
          child: const SyncStatusPage(),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('مزامنة بيانات المتجر'), findsOneWidget);
      expect(find.byKey(const ValueKey('sync_error_info_bar')), findsOneWidget);
      expect(find.text('تعارضات المزامنة'), findsOneWidget);
      expect(find.text('صنف #42'), findsOneWidget);
      expect(find.byKey(const ValueKey('sync_conflict_diff_op-conflict-1')), findsOneWidget);
      expect(find.text('Local Name'), findsOneWidget);
      expect(find.text('Server Name'), findsOneWidget);
      expect(find.byKey(const ValueKey('sync_export_backup_button')), findsOneWidget);
      expect(find.byKey(const ValueKey('sync_restore_backup_button')), findsOneWidget);
      expect(find.text('Server returned 503'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('sync_retry_failed_button')));
      expect(cubit.retryFailedCalls, 1);

      await tester.ensureVisible(
        find.byKey(const ValueKey('sync_resolve_server_op-conflict-1')),
      );
      // Cancel first -> must NOT discard local changes
      await tester.tap(
        find.byKey(const ValueKey('sync_resolve_server_op-conflict-1')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('sync_cancel_discard_local_button')),
      );
      await tester.pumpAndSettle();
      expect(cubit.resolvedOperationId, isNull);

      // Confirm -> resolves with serverWins
      await tester.tap(
        find.byKey(const ValueKey('sync_resolve_server_op-conflict-1')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('sync_confirm_discard_local_button')),
      );
      await tester.pumpAndSettle();
      expect(cubit.resolvedOperationId, 'op-conflict-1');
      expect(cubit.resolvedStrategy, ConflictResolutionStrategy.serverWins);

      await tester.tap(
        find.byKey(const ValueKey('sync_resolve_client_op-conflict-1')),
      );
      expect(cubit.resolvedStrategy, ConflictResolutionStrategy.clientWins);
    },
  );

  testWidgets(
    'disables sync controls in guest read-only mode on narrow dark screen and supports showAppBar: false',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final cubit = _FakeSyncCubit(
        const SyncState(phase: SyncPhase.guestReadOnly),
      );
      addTearDown(cubit.close);

      await tester.pumpWidget(
        _wrap(
          syncCubit: cubit,
          languageCode: 'en',
          themeMode: BkThemeMode.dark,
          child: const SyncStatusPage(showAppBar: false),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(AppBar), findsNothing);
      expect(find.byKey(const ValueKey('sync_guest_info_bar')), findsOneWidget);

      final syncButton = tester.widget<FilledButton>(
        find.byKey(const ValueKey('sync_now_button')),
      );
      expect(syncButton.onPressed, isNull);

      final autoSyncSwitch = tester.widget<Switch>(
        find.byKey(const ValueKey('sync_auto_sync_switch')),
      );
      expect(autoSyncSwitch.onChanged, isNull);
    },
  );
}
