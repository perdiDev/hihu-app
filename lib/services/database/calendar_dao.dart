part of '../app_database.dart';

extension AppDatabaseCalendarDao on AppDatabase {
  // ---------------------------------------------------------------------------
  // Calendars & Events
  // ---------------------------------------------------------------------------

  Future<List<CalendarInfoModel>> getCalendars(String userId) async {
    final db = await database;
    final rows = await db.query(
      'calendars',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'is_primary DESC, summary ASC',
    );
    return rows.map((row) {
      return CalendarInfoModel(
        id: row['id'] as String,
        summary: row['summary'] as String,
        primary: (row['is_primary'] as int? ?? 0) == 1,
        backgroundColorHex: row['background_color_hex'] as String?,
        accessRole: row['access_role'] as String? ?? 'reader',
        selected: (row['selected'] as int? ?? 1) == 1,
      );
    }).toList();
  }

  Future<void> upsertCalendar(
    String userId,
    CalendarInfoModel calendar, {
    DateTime? syncedAt,
  }) async {
    final db = await database;
    final syncIso = (syncedAt ?? DateTime.now()).toIso8601String();
    // Use INSERT ... ON CONFLICT DO UPDATE instead of ConflictAlgorithm.replace
    // so SQLite updates in place and does NOT fire ON DELETE CASCADE on `calendar_events`.
    await db.rawInsert(
      '''
      INSERT INTO calendars (
        id, user_id, summary, is_primary, background_color_hex,
        access_role, selected, synced_at
      )
      VALUES (?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        user_id = excluded.user_id,
        summary = excluded.summary,
        is_primary = excluded.is_primary,
        background_color_hex = excluded.background_color_hex,
        access_role = excluded.access_role,
        selected = excluded.selected,
        synced_at = excluded.synced_at
      ''',
      [
        calendar.id,
        userId,
        calendar.summary,
        calendar.primary ? 1 : 0,
        calendar.backgroundColorHex,
        calendar.accessRole,
        calendar.selected ? 1 : 0,
        syncIso,
      ],
    );
  }

  Future<void> replaceCalendars(
    String userId,
    List<CalendarInfoModel> calendars, {
    DateTime? syncedAt,
  }) async {
    final db = await database;
    final syncIso = (syncedAt ?? DateTime.now()).toIso8601String();
    final keepIds = calendars.map((c) => c.id).toSet();

    await db.transaction((txn) async {
      if (keepIds.isEmpty) {
        await txn.delete(
          'calendars',
          where: 'user_id = ? AND id != ?',
          whereArgs: [userId, CalendarInfoModel.localCalendarId],
        );
      } else {
        final placeholders = List.filled(keepIds.length, '?').join(',');
        await txn.delete(
          'calendars',
          where: 'user_id = ? AND id != ? AND id NOT IN ($placeholders)',
          whereArgs: [userId, CalendarInfoModel.localCalendarId, ...keepIds],
        );
      }

      final batch = txn.batch();
      for (final cal in calendars) {
        // Use INSERT ... ON CONFLICT DO UPDATE instead of ConflictAlgorithm.replace
        // so SQLite updates in place and does NOT fire ON DELETE CASCADE on `calendar_events`.
        batch.rawInsert(
          '''
          INSERT INTO calendars (
            id, user_id, summary, is_primary, background_color_hex,
            access_role, selected, synced_at
          )
          VALUES (?, ?, ?, ?, ?, ?, ?, ?)
          ON CONFLICT(id) DO UPDATE SET
            user_id = excluded.user_id,
            summary = excluded.summary,
            is_primary = excluded.is_primary,
            background_color_hex = excluded.background_color_hex,
            access_role = excluded.access_role,
            selected = excluded.selected,
            synced_at = excluded.synced_at
          ''',
          [
            cal.id,
            userId,
            cal.summary,
            cal.primary ? 1 : 0,
            cal.backgroundColorHex,
            cal.accessRole,
            cal.selected ? 1 : 0,
            syncIso,
          ],
        );
      }
      batch.insert(
        'sync_meta',
        {
          'key': '$userId:calendars',
          'value': syncIso,
          'updated_at': syncIso,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await batch.commit(noResult: true);
    });
  }

  Future<List<CalendarEventModel>> getEventsInRange(
    String userId, {
    required DateTime timeMin,
    required DateTime timeMax,
  }) async {
    final db = await database;
    final rows = await db.query(
      'calendar_events',
      where: 'user_id = ? AND start_at < ? AND end_at >= ?',
      whereArgs: [
        userId,
        timeMax.toIso8601String(),
        timeMin.toIso8601String(),
      ],
      orderBy: 'is_all_day DESC, start_at ASC',
    );
    return rows.map(_eventFromRow).toList();
  }

  Future<void> replaceEventsInRange(
    String userId, {
    required DateTime timeMin,
    required DateTime timeMax,
    required List<CalendarEventModel> events,
    DateTime? syncedAt,
  }) async {
    final db = await database;
    final syncIso = (syncedAt ?? DateTime.now()).toIso8601String();

    await db.transaction((txn) async {
      await txn.delete(
        'calendar_events',
        where:
            "user_id = ? AND start_at < ? AND end_at >= ? AND calendar_id != ? AND id NOT LIKE 'local_%'",
        whereArgs: [
          userId,
          timeMax.toIso8601String(),
          timeMin.toIso8601String(),
          CalendarInfoModel.localCalendarId,
        ],
      );
      final batch = txn.batch();
      for (final event in events) {
        batch.insert(
          'calendar_events',
          _eventToRow(userId, event, syncIso),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> upsertCalendarEvent(
    String userId,
    CalendarEventModel event,
  ) async {
    final db = await database;
    final syncIso = DateTime.now().toIso8601String();
    await db.insert(
      'calendar_events',
      _eventToRow(userId, event, syncIso),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteCalendarEvent(
    String userId, {
    required String calendarId,
    required String eventId,
  }) async {
    final db = await database;
    await db.delete(
      'calendar_events',
      where: 'user_id = ? AND calendar_id = ? AND id = ?',
      whereArgs: [userId, calendarId, eventId],
    );
  }
}

Map<String, Object?> _eventToRow(
  String userId,
  CalendarEventModel event,
  String syncIso,
) {
  return {
    'id': event.id,
    'calendar_id': event.calendarId,
    'user_id': userId,
    'title': event.title,
    'start_at': event.start.toIso8601String(),
    'end_at': event.end.toIso8601String(),
    'is_all_day': event.isAllDay ? 1 : 0,
    'description': event.description,
    'location': event.location,
    'calendar_summary': event.calendarSummary,
    'color_hex': event.colorHex,
    'html_link': event.htmlLink,
    'is_read_only': event.isReadOnly ? 1 : 0,
    'synced_at': syncIso,
  };
}

CalendarEventModel _eventFromRow(Map<String, Object?> row) {
  return CalendarEventModel(
    id: row['id'] as String,
    calendarId: row['calendar_id'] as String,
    title: row['title'] as String,
    start: DateTime.parse(row['start_at'] as String),
    end: DateTime.parse(row['end_at'] as String),
    isAllDay: (row['is_all_day'] as int? ?? 0) == 1,
    description: row['description'] as String? ?? '',
    location: row['location'] as String? ?? '',
    calendarSummary: row['calendar_summary'] as String? ?? '',
    colorHex: row['color_hex'] as String?,
    htmlLink: row['html_link'] as String?,
    isReadOnly: (row['is_read_only'] as int? ?? 0) == 1,
  );
}
