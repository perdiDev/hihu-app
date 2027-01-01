import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/models/habit_log_model.dart';
import 'package:hihuu/models/habit_model.dart';
import 'package:hihuu/services/app_database.dart';
import 'package:hihuu/services/backend_habits_client.dart';
import 'package:hihuu/services/habits_sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeHabitsDb implements HabitsSyncStore {
  final List<PendingMutation> mutations = [];
  final Map<String, HabitModel> habits = {};
  final Map<String, HabitLogModel> logs = {};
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
  Future<void> upsertHabit(HabitModel habit) async {
    habits[habit.id] = habit;
  }

  @override
  Future<void> deleteHabit(String userId, String habitId) async {
    habits.remove(habitId);
  }

  @override
  Future<List<HabitLogModel>> getHabitLogs(
    String userId, {
    String? sinceDateKey,
  }) async =>
      logs.values.toList();

  @override
  Future<void> upsertHabitLog(HabitLogModel log) async {
    logs[log.id] = log;
  }

  @override
  Future<void> deleteHabitLog(
    String userId,
    String habitId,
    String dateKey,
  ) async {
    logs.removeWhere((_, l) => l.habitId == habitId && l.dateKey == dateKey);
  }
}

class _FakeHabitsClient extends Fake implements BackendHabitsClient {
  bool offline = false;
  final List<String> calls = [];
  List<HabitModel> remoteHabits = [];
  Set<String> deletedHabitIds = {};
  List<HabitLogModel> remoteLogs = [];
  Set<String> deletedLogIds = {};
  int serverTime = 1767000200;

  @override
  bool get isConfigured => true;

  void _checkOnline() {
    if (offline) throw const SocketException('Offline');
  }

  @override
  Future<HabitModel> createHabit(HabitModel habit) async {
    _checkOnline();
    calls.add('createHabit:${habit.id}:${habit.title}');
    return habit;
  }

  @override
  Future<HabitModel> updateHabit(
    HabitModel habit, {
    int? expectedVersion,
  }) async {
    _checkOnline();
    calls.add('updateHabit:${habit.id}:${habit.title}');
    return habit;
  }

  @override
  Future<void> deleteHabit(String habitId, {int? expectedVersion}) async {
    _checkOnline();
    calls.add('deleteHabit:$habitId');
  }

  @override
  Future<({List<HabitModel> habits, int serverTime, Set<String> deletedIds})>
      fetchHabits({
    int? updatedSince,
    bool includeDeleted = false,
    String userId = '',
  }) async {
    _checkOnline();
    return (
      habits: remoteHabits,
      serverTime: serverTime,
      deletedIds: deletedHabitIds,
    );
  }

  @override
  Future<HabitLogModel> upsertHabitLog(HabitLogModel log) async {
    _checkOnline();
    calls.add('upsertHabitLog:${log.id}');
    return log;
  }

  @override
  Future<void> deleteHabitLog(String logId, {int? expectedVersion}) async {
    _checkOnline();
    calls.add('deleteHabitLog:$logId');
  }

  @override
  Future<({List<HabitLogModel> logs, int serverTime, Set<String> deletedIds})>
      fetchHabitLogs({
    String? habitId,
    String? dateFrom,
    String? dateTo,
    int? updatedSince,
    bool includeDeleted = false,
    String userId = '',
  }) async {
    _checkOnline();
    return (
      logs: remoteLogs,
      serverTime: serverTime,
      deletedIds: deletedLogIds,
    );
  }
}

void main() {
  const userId = 'u1';
  late _FakeHabitsDb db;
  late _FakeHabitsClient client;
  late HabitsSyncService service;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = _FakeHabitsDb();
    client = _FakeHabitsClient();
    service = HabitsSyncService(store: db, client: client);
  });

  HabitModel makeHabit(String id, String title) {
    final now = DateTime(2026, 12, 30, 8, 0);
    return HabitModel(
      id: id,
      userId: userId,
      title: title,
      createdAt: now,
      updatedAt: now,
    );
  }

  HabitLogModel makeLog(String id, String habitId, String dateKey) {
    return HabitLogModel(
      id: id,
      habitId: habitId,
      userId: userId,
      dateKey: dateKey,
      completedCount: 1,
      isCompleted: true,
    );
  }

  test('coalesces offline habit and habit log mutations per entity', () async {
    client.offline = true;
    await service.pushHabitUpsert(makeHabit('h1', 'Read 10m'));
    await service.pushHabitUpsert(makeHabit('h1', 'Read 20m'));
    expect(db.mutations, hasLength(1));
    expect(db.mutations.single.taskListId, HabitsSyncService.habitsBucket);
    expect(db.mutations.single.decodePayload()['title'], 'Read 20m');

    await service.pushHabitLogUpsert(makeLog('l1', 'h1', '2026-12-30'));
    await service.pushHabitLogDelete(
      userId,
      'l1',
      habitId: 'h1',
      dateKey: '2026-12-30',
    );
    expect(db.mutations, hasLength(2));
    final logMut = db.mutations.last;
    expect(logMut.taskListId, HabitsSyncService.habitLogsBucket);
    expect(logMut.operation, HabitsSyncService.opHabitLogDelete);
  });

  test('pullAll replays queued mutations FIFO and applies remote tombstones',
      () async {
    client.offline = true;
    await service.pushHabitUpsert(makeHabit('h1', 'Meditate'));
    await service.pushHabitLogUpsert(makeLog('l1', 'h1', '2026-12-30'));
    await service.pushHabitDelete(userId, 'h-old');

    db.habits['h-gone'] = makeHabit('h-gone', 'Removed remotely');
    db.logs['l-gone'] = makeLog('l-gone', 'h1', '2026-12-29');

    client.offline = false;
    client.deletedHabitIds = {'h-gone'};
    client.deletedLogIds = {'l-gone'};
    client.remoteHabits = [makeHabit('h-new', 'Walk')];

    final res = await service.pullAll(userId);
    expect(res.replayedCount, 3);
    expect(res.remainingPendingCount, 0);
    expect(res.habitsDeleted, 1);
    expect(res.logsDeleted, 1);
    expect(db.habits.containsKey('h-gone'), isFalse);
    expect(db.habits['h-new']?.title, 'Walk');
    expect(db.logs.containsKey('l-gone'), isFalse);
    expect(
      client.calls,
      equals([
        'updateHabit:h1:Meditate',
        'deleteHabit:h-old',
        'upsertHabitLog:l1',
      ]),
    );
  });
}
