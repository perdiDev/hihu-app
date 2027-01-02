import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/l10n/app_localizations.dart';
import 'package:hihuu/providers/sync_status_controller.dart';
import 'package:hihuu/services/app_database.dart';
import 'package:hihuu/services/connectivity_service.dart';
import 'package:hihuu/widgets/offline_status_strip.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _FakePendingStore implements SyncStatusPendingStore {
  @override
  Future<void> clearAllPendingMutations(String userId) async {}

  @override
  Future<void> deletePendingMutation(int id) async {}

  @override
  Future<List<PendingMutation>> getPendingMutations(
    String userId, {
    bool includeFailed = false,
  }) async =>
      const [];

  @override
  Future<void> retryFailedMutation(int id) async {}
}

void main() {
  group('ConnectivityService.hasNetworkResult', () {
    test('returns false when empty or only none', () {
      expect(ConnectivityService.hasNetworkResult(const []), isFalse);
      expect(
        ConnectivityService.hasNetworkResult(const [ConnectivityResult.none]),
        isFalse,
      );
    });

    test('returns true when any active interface is present', () {
      expect(
        ConnectivityService.hasNetworkResult(const [ConnectivityResult.wifi]),
        isTrue,
      );
      expect(
        ConnectivityService.hasNetworkResult(
          const [ConnectivityResult.mobile],
        ),
        isTrue,
      );
      expect(
        ConnectivityService.hasNetworkResult(
          const [ConnectivityResult.none, ConnectivityResult.wifi],
        ),
        isTrue,
      );
    });
  });

  group('SyncStatusController device offline state', () {
    test('stops syncing and reports offline when device goes offline', () {
      final controller = SyncStatusController(pendingStore: _FakePendingStore());
      controller.setCloudEnabled(true);
      controller.beginSync();
      expect(controller.status, AppSyncStatus.syncing);

      controller.updateDeviceOffline(true);
      expect(controller.isDeviceOffline, isTrue);
      expect(controller.isSyncing, isFalse);
      expect(controller.status, AppSyncStatus.offline);
    });

    test('remains localOnly when cloud sync is disabled', () {
      final controller = SyncStatusController(pendingStore: _FakePendingStore());
      controller.updateDeviceOffline(true);
      expect(controller.status, AppSyncStatus.localOnly);
    });
  });

  group('OfflineStatusStrip widget', () {
    Widget wrap(SyncStatusController controller) {
      return ChangeNotifierProvider<SyncStatusController>.value(
        value: controller,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('id'),
          home: Scaffold(body: OfflineStatusStrip()),
        ),
      );
    }

    testWidgets('hides when online and shows when offline with cloud enabled',
        (tester) async {
      final controller = SyncStatusController(pendingStore: _FakePendingStore());
      controller.setCloudEnabled(true);

      await tester.pumpWidget(wrap(controller));
      expect(find.text('Offline · Data lokal'), findsNothing);

      controller.updateDeviceOffline(true);
      await tester.pumpAndSettle();
      expect(find.text('Offline · Data lokal'), findsOneWidget);

      controller.updateDeviceOffline(false);
      await tester.pumpAndSettle();
      expect(find.text('Offline · Data lokal'), findsNothing);
    });
  });
}
