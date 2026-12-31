import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/providers/sync_status_controller.dart';
import 'package:hihuu/services/app_database.dart';
import 'package:hihuu/services/realtime_sync_service.dart';
import 'package:hihuu/theme/app_theme.dart';
import 'package:hihuu/widgets/sync_status_icon.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _FakeSyncDb implements SyncStatusPendingStore {
  final List<PendingMutation> mutations = [];
  int clearedCount = 0;

  @override
  Future<List<PendingMutation>> getPendingMutations(
    String userId, {
    bool includeFailed = false,
  }) async =>
      mutations
          .where((m) => m.userId == userId && (includeFailed || !m.isFailed))
          .toList();

  @override
  Future<void> clearAllPendingMutations(String userId) async {
    clearedCount += mutations.length;
    mutations.removeWhere((m) => m.userId == userId);
  }

  @override
  Future<void> retryFailedMutation(int id) async {
    final idx = mutations.indexWhere((m) => m.id == id);
    if (idx == -1) return;
    final m = mutations[idx];
    mutations[idx] = PendingMutation(
      id: m.id,
      userId: m.userId,
      mutationId: m.mutationId,
      operation: m.operation,
      entityId: m.entityId,
      taskListId: m.taskListId,
      payloadJson: m.payloadJson,
      status: 'pending',
      retryCount: 0,
      lastError: m.lastError,
      createdAt: m.createdAt,
      updatedAt: m.updatedAt,
    );
  }

  @override
  Future<void> deletePendingMutation(int id) async {
    mutations.removeWhere((m) => m.id == id);
  }
}

void main() {
  PendingMutation makeMut(int id, String bucket) {
    final now = DateTime(2026, 12, 30, 10, 0);
    return PendingMutation(
      id: id,
      userId: 'u1',
      operation: 'upsert',
      entityId: 'e-$id',
      taskListId: bucket,
      payloadJson: '{}',
      createdAt: now,
      updatedAt: now,
    );
  }

  group('SyncStatusController', () {
    test('transitions cleanly across localOnly, offline, synced, syncing, pending, error',
        () async {
      final db = _FakeSyncDb();
      final ctrl = SyncStatusController(pendingStore: db);

      expect(ctrl.status, AppSyncStatus.localOnly);

      ctrl.setCloudEnabled(true);
      expect(ctrl.status, AppSyncStatus.offline);

      ctrl.updateConnectionState(RealtimeConnectionState.connected);
      expect(ctrl.status, AppSyncStatus.synced);

      ctrl.beginSync();
      expect(ctrl.status, AppSyncStatus.syncing);

      ctrl.endSync(error: 'Network timeout');
      expect(ctrl.status, AppSyncStatus.error);
      expect(ctrl.lastError, 'Network timeout');

      ctrl.endSync();
      expect(ctrl.status, AppSyncStatus.synced);
      expect(ctrl.lastSyncedAt, isNotNull);

      db.mutations.addAll([
        makeMut(1, '__notes__'),
        makeMut(2, '__notes__'),
        makeMut(3, '__habits__'),
        makeMut(4, 'primary'),
      ]);
      await ctrl.refreshPendingCount('u1');
      expect(ctrl.status, AppSyncStatus.pending);
      expect(ctrl.pendingCount, 4);
      expect(ctrl.pendingByDomain['Notes'], 2);
      expect(ctrl.pendingByDomain['Habits'], 1);
      expect(ctrl.pendingByDomain['Tasks'], 1);

      await ctrl.clearPendingQueue('u1');
      expect(ctrl.pendingCount, 0);
      expect(ctrl.pendingByDomain, isEmpty);
      expect(ctrl.status, AppSyncStatus.synced);
    });

    test('surfaces dead-letter mutations as error state with retry and dismiss',
        () async {
      final db = _FakeSyncDb();
      final ctrl = SyncStatusController(pendingStore: db);
      ctrl.setCloudEnabled(true);
      ctrl.updateConnectionState(RealtimeConnectionState.connected);

      final now = DateTime(2026, 12, 30, 10, 0);
      db.mutations.add(
        PendingMutation(
          id: 99,
          userId: 'u1',
          mutationId: 'mut-99',
          operation: 'update',
          entityId: 'task-99',
          taskListId: 'primary',
          payloadJson: '{}',
          status: 'failed',
          retryCount: 1,
          lastError: 'HTTP 404: Task not found',
          createdAt: now,
          updatedAt: now,
        ),
      );

      await ctrl.refreshPendingCount('u1');
      expect(ctrl.pendingCount, 0);
      expect(ctrl.deadLetterCount, 1);
      expect(ctrl.status, AppSyncStatus.error);

      await ctrl.retryFailedMutation('u1', 99);
      expect(ctrl.deadLetterCount, 0);
      expect(ctrl.pendingCount, 1);
      expect(ctrl.status, AppSyncStatus.pending);

      await ctrl.dismissFailedMutation('u1', 99);
      expect(ctrl.pendingCount, 0);
      expect(ctrl.status, AppSyncStatus.synced);
    });
  });

  group('SyncStatusIcon widget', () {
    Widget wrap(SyncStatusController ctrl, {VoidCallback? onTap, VoidCallback? onLongPress}) {
      return ChangeNotifierProvider<SyncStatusController>.value(
        value: ctrl,
        child: MaterialApp(
          theme: AppTheme.light(const Color(0xFF4F7CAC)),
          home: Scaffold(
            body: Center(
              child: SyncStatusIcon(
                onTap: onTap,
                onLongPress: onLongPress,
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('hides when localOnly and shows cloud icons for cloud states',
        (tester) async {
      final db = _FakeSyncDb();
      final ctrl = SyncStatusController(pendingStore: db);
      var tapped = 0;
      var longPressed = 0;

      await tester.pumpWidget(
        wrap(
          ctrl,
          onTap: () => tapped++,
          onLongPress: () => longPressed++,
        ),
      );
      expect(find.byIcon(LucideIcons.cloudCheck), findsNothing);

      ctrl.setCloudEnabled(true);
      ctrl.updateConnectionState(RealtimeConnectionState.connected);
      await tester.pump();
      expect(find.byIcon(LucideIcons.cloudCheck), findsOneWidget);

      await tester.tap(find.byType(SyncStatusIcon));
      expect(tapped, 1);

      await tester.longPress(find.byType(SyncStatusIcon));
      expect(longPressed, 1);

      ctrl.endSync(error: 'Oops');
      await tester.pump();
      expect(find.byIcon(LucideIcons.cloudAlert), findsOneWidget);
    });
  });
}
