import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/models/focus_session_model.dart';
import 'package:hihuu/services/app_database.dart';
import 'package:hihuu/services/backend_focus_client.dart';
import 'package:hihuu/services/focus_sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeFocusDb implements FocusSyncStore {
  final List<PendingMutation> mutations = [];
  final Map<String, FocusSessionModel> sessions = {};
  int _nextId = 1;

  @override
  Future<int> enqueuePendingMutation({
    required String userId,
    required String operation,
    required String entityId,
    required String taskListId,
    required Map<String, Object?> payload,
    DateTime? now,
  }) async {
    final stamp = now ?? DateTime.now();
    final id = _nextId++;
    mutations.add(
      PendingMutation(
        id: id,
        userId: userId,
        operation: operation,
        entityId: entityId,
        taskListId: taskListId,
        payloadJson: jsonEncode(payload),
        createdAt: stamp,
        updatedAt: stamp,
      ),
    );
    return id;
  }

  @override
  Future<List<PendingMutation>> getPendingMutations(String userId) async {
    final list = mutations.where((m) => m.userId == userId).toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    return list;
  }

  @override
  Future<void> clearPendingMutationsForEntity(
    String userId,
    String entityId,
  ) async {
    mutations.removeWhere(
      (m) => m.userId == userId && m.entityId == entityId,
    );
  }

  @override
  Future<void> deletePendingMutation(int id) async {
    mutations.removeWhere((m) => m.id == id);
  }

  @override
  Future<void> markPendingMutationFailed(
    int id,
    String error, {
    DateTime? nextRetryAt,
    bool deadLetter = false,
    DateTime? now,
  }) async {
    final idx = mutations.indexWhere((m) => m.id == id);
    if (idx < 0) return;
    final m = mutations[idx];
    mutations[idx] = PendingMutation(
      id: m.id,
      mutationId: m.mutationId,
      userId: m.userId,
      operation: m.operation,
      entityId: m.entityId,
      taskListId: m.taskListId,
      payloadJson: m.payloadJson,
      status: deadLetter ? 'failed' : 'pending',
      retryCount: m.retryCount + 1,
      lastError: error,
      nextRetryAt: deadLetter ? null : nextRetryAt,
      createdAt: m.createdAt,
      updatedAt: now ?? DateTime.now(),
    );
  }

  @override
  Future<void> insertFocusSession(FocusSessionModel session) async {
    sessions[session.id] = session;
  }

  @override
  Future<int> deleteFocusSession(String userId, String sessionId) async {
    return sessions.remove(sessionId) != null ? 1 : 0;
  }
}

class _FakeFocusClient extends Fake implements BackendFocusClient {
  bool offline = false;
  final List<String> calls = [];
  List<FocusSessionModel> remoteSessions = [];
  Set<String> deletedIds = {};
  int serverTime = 1767000300;

  @override
  bool get isConfigured => true;

  void _checkOnline() {
    if (offline) throw const SocketException('Offline');
  }

  @override
  Future<FocusSessionModel> upsertFocusSession(FocusSessionModel session) async {
    _checkOnline();
    calls.add('upsert:${session.id}:${session.durationMinutes}');
    return session;
  }

  @override
  Future<void> deleteFocusSession(String sessionId) async {
    _checkOnline();
    calls.add('delete:$sessionId');
  }

  @override
  Future<
      ({
        List<FocusSessionModel> sessions,
        int serverTime,
        Set<String> deletedIds,
      })> fetchFocusSessions({
    int? updatedSince,
    bool includeDeleted = false,
    String userId = '',
  }) async {
    _checkOnline();
    return (
      sessions: remoteSessions,
      serverTime: serverTime,
      deletedIds: deletedIds,
    );
  }
}

void main() {
  const userId = 'u1';
  late _FakeFocusDb db;
  late _FakeFocusClient client;
  late FocusSyncService service;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = _FakeFocusDb();
    client = _FakeFocusClient();
    service = FocusSyncService(store: db, client: client);
  });

  FocusSessionModel makeSession(String id, int minutes) {
    return FocusSessionModel(
      id: id,
      userId: userId,
      taskTitle: 'Deep work',
      durationMinutes: minutes,
      mode: FocusTimerMode.focus,
      completedAt: DateTime(2026, 12, 30, 9, 30),
    );
  }

  test('coalesces offline focus session mutations per entity', () async {
    client.offline = true;
    await service.pushSessionUpsert(makeSession('f1', 25));
    await service.pushSessionUpsert(makeSession('f1', 50));

    expect(db.mutations, hasLength(1));
    expect(db.mutations.single.taskListId, FocusSyncService.focusBucket);
    expect(db.mutations.single.decodePayload()['duration_minutes'], 50);

    await service.pushSessionDelete(userId, 'f1');
    expect(db.mutations, hasLength(1));
    expect(db.mutations.single.operation, FocusSyncService.opFocusDelete);
  });

  test('pullAll replays queued mutations FIFO and inserts remote sessions',
      () async {
    client.offline = true;
    await service.pushSessionUpsert(makeSession('f1', 25));
    await service.pushSessionDelete(userId, 'f2');

    client.offline = false;
    client.remoteSessions = [makeSession('f-remote', 45)];

    final res = await service.pullAll(userId);
    expect(res.replayedCount, 2);
    expect(res.remainingPendingCount, 0);
    expect(res.upsertedCount, 1);
    expect(db.sessions['f-remote']?.durationMinutes, 45);
    expect(
      client.calls,
      equals(['upsert:f1:25', 'delete:f2']),
    );
  });
}
