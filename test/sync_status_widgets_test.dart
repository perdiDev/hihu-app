import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/models/app_theme_preset.dart';
import 'package:hihuu/providers/sync_status_controller.dart';
import 'package:hihuu/services/app_database.dart';
import 'package:hihuu/services/realtime_sync_service.dart';
import 'package:hihuu/theme/app_theme.dart';
import 'package:hihuu/widgets/sync_status_icon.dart';
import 'package:hihuu/widgets/sync_status_sheet.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _FakePendingStore implements SyncStatusPendingStore {
  final List<PendingMutation> mutations = [];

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

PendingMutation _mutation(
  int id,
  String bucket,
  String entityId, {
  String operation = 'upsert',
  int retryCount = 0,
  String? lastError,
}) {
  final now = DateTime(2026, 12, 30, 10, 0);
  return PendingMutation(
    id: id,
    userId: 'u1',
    operation: operation,
    entityId: entityId,
    taskListId: bucket,
    payloadJson: jsonEncode({'id': entityId}),
    retryCount: retryCount,
    lastError: lastError,
    createdAt: now,
    updatedAt: now,
  );
}

Widget _wrapWithSync({
  required SyncStatusController controller,
  required Widget child,
}) {
  return ChangeNotifierProvider<SyncStatusController>.value(
    value: controller,
    child: MaterialApp(
      theme: AppTheme.fromConfig(
        const AppThemeConfig(preset: AppThemePreset.minimal),
        brightness: Brightness.light,
      ),
      home: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  late _FakePendingStore store;
  late SyncStatusController controller;

  setUp(() {
    store = _FakePendingStore();
    controller = SyncStatusController(pendingStore: store);
  });

  group('SyncStatusIcon', () {
    testWidgets('hides when localOnly by default, shows when requested',
        (tester) async {
      await tester.pumpWidget(
        _wrapWithSync(
          controller: controller,
          child: const SyncStatusIcon(),
        ),
      );
      expect(find.byIcon(LucideIcons.smartphone), findsNothing);

      await tester.pumpWidget(
        _wrapWithSync(
          controller: controller,
          child: const SyncStatusIcon(showWhenLocalOnly: true),
        ),
      );
      expect(find.byIcon(LucideIcons.smartphone), findsOneWidget);
    });

    testWidgets('renders icons for offline, synced, syncing, pending, error',
        (tester) async {
      var tapCount = 0;
      await tester.pumpWidget(
        _wrapWithSync(
          controller: controller,
          child: SyncStatusIcon(onTap: () => tapCount += 1),
        ),
      );

      controller.setCloudEnabled(true);
      await tester.pump();
      expect(find.byIcon(LucideIcons.cloudOff), findsOneWidget);

      controller.updateConnectionState(RealtimeConnectionState.connected);
      await tester.pump();
      expect(find.byIcon(LucideIcons.cloudCheck), findsOneWidget);

      await tester.tap(find.byType(SyncStatusIcon));
      expect(tapCount, 1);

      controller.beginSync();
      await tester.pump();
      expect(find.byIcon(LucideIcons.refreshCw), findsOneWidget);

      await tester.tap(find.byType(SyncStatusIcon));
      expect(tapCount, 1);

      controller.endSync(error: 'Network timeout');
      await tester.pump();
      expect(find.byIcon(LucideIcons.cloudAlert), findsOneWidget);

      store.mutations.add(_mutation(1, '__journal_templates__', 'tpl-1'));
      await controller.refreshPendingCount('u1');
      await tester.pump();
      expect(find.byIcon(LucideIcons.cloudUpload), findsOneWidget);
    });
  });

  group('SyncStatusSheet', () {
    testWidgets('shows breakdown, error, and confirms before clearing queue',
        (tester) async {
      controller.setCloudEnabled(true);
      controller.updateConnectionState(RealtimeConnectionState.connected);
      controller.endSync(error: 'Server 503');
      store.mutations.addAll([
        _mutation(
          1,
          '__notes__',
          'n1',
          operation: 'note_upsert',
          retryCount: 2,
          lastError: 'HTTP 422 validation failed: title too long',
        ),
        _mutation(
          2,
          '__journal_templates__',
          'tpl-1',
          operation: 'journal_template_upsert',
          retryCount: 1,
          lastError: 'SocketException: Offline',
        ),
      ]);
      await controller.refreshPendingCount('u1');

      var synced = 0;
      var cleared = 0;

      await tester.pumpWidget(
        _wrapWithSync(
          controller: controller,
          child: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => SyncStatusSheet.show(
                context,
                onSyncNow: () async => synced += 1,
                onClearQueue: () async => cleared += 1,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Status Sinkronisasi'), findsOneWidget);
      expect(find.text('2 perubahan menunggu'), findsOneWidget);
      expect(find.text('Notes'), findsOneWidget);
      expect(find.text('Journal Templates'), findsOneWidget);
      expect(find.text('Detail antrean'), findsOneWidget);
      expect(find.text('Validasi (4xx)'), findsOneWidget);
      expect(find.text('Jaringan'), findsOneWidget);
      expect(find.text('2x gagal'), findsOneWidget);
      expect(find.text('1x gagal'), findsOneWidget);
      expect(find.text('Server 503'), findsOneWidget);

      // Cancel confirmation dialog does not clear the queue.
      await tester.tap(find.text('Hapus antrean'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Hapus antrean offline?'), findsOneWidget);

      await tester.tap(find.text('Batal'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(cleared, 0);

      // Confirming clears the queue and closes the sheet.
      await tester.tap(find.text('Hapus antrean'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text('Hapus'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(cleared, 1);

      // Re-open and trigger manual sync.
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text('Sync sekarang'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(synced, 1);
    });
  });
}
