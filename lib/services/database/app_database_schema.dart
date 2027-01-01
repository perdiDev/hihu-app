part of '../app_database.dart';

Future<void> _createAppDatabaseSchema(Database db, int version) async {
  final batch = db.batch();

  batch.execute('''
    CREATE TABLE sessions (
      user_id TEXT PRIMARY KEY,
      email TEXT NOT NULL,
      display_name TEXT,
      photo_url TEXT,
      last_active_list_id TEXT,
      last_signed_in_at TEXT,
      last_verified_at TEXT,
      has_calendar_access INTEGER NOT NULL DEFAULT 0,
      is_active INTEGER NOT NULL DEFAULT 1
    )
  ''');

  batch.execute('''
    CREATE TABLE task_lists (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      title TEXT NOT NULL,
      is_archived INTEGER NOT NULL DEFAULT 0,
      icon TEXT,
      updated_at TEXT,
      synced_at TEXT NOT NULL
    )
  ''');

  batch.execute('''
    CREATE TABLE tasks (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      task_list_id TEXT NOT NULL,
      title TEXT NOT NULL,
      notes TEXT NOT NULL DEFAULT '',
      priority TEXT NOT NULL DEFAULT 'none',
      status TEXT NOT NULL DEFAULT 'todo',
      is_completed INTEGER NOT NULL DEFAULT 0,
      due_date TEXT,
      due_time TEXT,
      repeat_days TEXT NOT NULL DEFAULT '',
      recurrence_json TEXT,
      is_starred INTEGER NOT NULL DEFAULT 0,
      remind_before_minutes INTEGER NOT NULL DEFAULT 60,
      parent_id TEXT,
      position TEXT,
      updated_at TEXT,
      completed_at TEXT,
      synced_at TEXT NOT NULL,
      FOREIGN KEY (task_list_id) REFERENCES task_lists(id) ON DELETE CASCADE
    )
  ''');

  batch.execute('''
    CREATE TABLE calendars (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      summary TEXT NOT NULL,
      is_primary INTEGER NOT NULL DEFAULT 0,
      background_color_hex TEXT,
      access_role TEXT NOT NULL DEFAULT 'reader',
      selected INTEGER NOT NULL DEFAULT 1,
      synced_at TEXT NOT NULL
    )
  ''');

  batch.execute('''
    CREATE TABLE calendar_events (
      id TEXT NOT NULL,
      calendar_id TEXT NOT NULL,
      user_id TEXT NOT NULL,
      title TEXT NOT NULL,
      start_at TEXT NOT NULL,
      end_at TEXT NOT NULL,
      is_all_day INTEGER NOT NULL DEFAULT 0,
      description TEXT NOT NULL DEFAULT '',
      location TEXT NOT NULL DEFAULT '',
      calendar_summary TEXT NOT NULL DEFAULT '',
      color_hex TEXT,
      html_link TEXT,
      is_read_only INTEGER NOT NULL DEFAULT 0,
      synced_at TEXT NOT NULL,
      PRIMARY KEY (id, calendar_id),
      FOREIGN KEY (calendar_id) REFERENCES calendars(id) ON DELETE CASCADE
    )
  ''');

  batch.execute('''
    CREATE TABLE sync_meta (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''');

  batch.execute('''
    CREATE TABLE notes (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      title TEXT NOT NULL DEFAULT '',
      content TEXT NOT NULL DEFAULT '',
      checklist_json TEXT NOT NULL DEFAULT '[]',
      tags_json TEXT NOT NULL DEFAULT '[]',
      color TEXT NOT NULL DEFAULT 'none',
      is_pinned INTEGER NOT NULL DEFAULT 0,
      is_archived INTEGER NOT NULL DEFAULT 0,
      is_trashed INTEGER NOT NULL DEFAULT 0,
      trashed_at TEXT,
      is_locked INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''');

  batch.execute('''
    CREATE TABLE focus_sessions (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      task_id TEXT,
      task_title TEXT,
      duration_minutes INTEGER NOT NULL,
      mode TEXT NOT NULL DEFAULT 'focus',
      completed_at TEXT NOT NULL
    )
  ''');

  batch.execute('''
    CREATE TABLE pending_mutations (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id TEXT NOT NULL,
      mutation_id TEXT,
      operation TEXT NOT NULL,
      entity_id TEXT NOT NULL,
      task_list_id TEXT NOT NULL,
      payload_json TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'pending',
      retry_count INTEGER NOT NULL DEFAULT 0,
      last_error TEXT,
      next_retry_at TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''');

  batch.execute('''
    CREATE TABLE habits (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      title TEXT NOT NULL,
      description TEXT NOT NULL DEFAULT '',
      icon_key TEXT NOT NULL DEFAULT 'check',
      color_hex TEXT NOT NULL DEFAULT '#4F7CAC',
      habit_type TEXT NOT NULL DEFAULT 'build',
      frequency TEXT NOT NULL DEFAULT 'daily',
      target_days_json TEXT NOT NULL DEFAULT '[1,2,3,4,5,6,7]',
      target_count INTEGER NOT NULL DEFAULT 1,
      unit TEXT NOT NULL DEFAULT '',
      step_size INTEGER NOT NULL DEFAULT 1,
      category TEXT NOT NULL DEFAULT '',
      focus_duration_minutes INTEGER NOT NULL DEFAULT 0,
      weekly_target INTEGER NOT NULL DEFAULT 0,
      reminder_time TEXT,
      time_of_day TEXT NOT NULL DEFAULT 'anytime',
      start_date TEXT,
      end_mode TEXT NOT NULL DEFAULT 'none',
      end_date TEXT,
      end_repetitions INTEGER,
      is_archived INTEGER NOT NULL DEFAULT 0,
      is_trashed INTEGER NOT NULL DEFAULT 0,
      trashed_at TEXT,
      sort_order INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''');

  batch.execute('''
    CREATE TABLE habit_logs (
      id TEXT PRIMARY KEY,
      habit_id TEXT NOT NULL,
      user_id TEXT NOT NULL,
      date_key TEXT NOT NULL,
      completed_count INTEGER NOT NULL DEFAULT 0,
      is_completed INTEGER NOT NULL DEFAULT 0,
      is_skipped INTEGER NOT NULL DEFAULT 0,
      completed_at TEXT,
      note TEXT NOT NULL DEFAULT '',
      FOREIGN KEY (habit_id) REFERENCES habits(id) ON DELETE CASCADE
    )
  ''');

  batch.execute('''
    CREATE TABLE journal_templates (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      name TEXT NOT NULL,
      description TEXT NOT NULL DEFAULT '',
      icon_key TEXT NOT NULL DEFAULT 'book',
      color_hex TEXT NOT NULL DEFAULT '#4F7CAC',
      sections_json TEXT NOT NULL DEFAULT '[]',
      default_tags_json TEXT NOT NULL DEFAULT '[]',
      is_default INTEGER NOT NULL DEFAULT 0,
      sort_order INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''');

  batch.execute('''
    CREATE TABLE journals (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      date_key TEXT NOT NULL,
      template_id TEXT,
      template_name TEXT NOT NULL DEFAULT '',
      title TEXT NOT NULL DEFAULT '',
      content TEXT NOT NULL DEFAULT '',
      sections_json TEXT NOT NULL DEFAULT '[]',
      mood TEXT NOT NULL DEFAULT 'none',
      tags_json TEXT NOT NULL DEFAULT '[]',
      color TEXT NOT NULL DEFAULT 'none',
      is_pinned INTEGER NOT NULL DEFAULT 0,
      is_locked INTEGER NOT NULL DEFAULT 0,
      is_trashed INTEGER NOT NULL DEFAULT 0,
      trashed_at TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''');

  batch.execute('''
    CREATE TABLE trashed_tasks (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      task_list_id TEXT NOT NULL,
      task_list_title TEXT NOT NULL DEFAULT '',
      title TEXT NOT NULL,
      payload_json TEXT NOT NULL,
      trashed_at TEXT NOT NULL
    )
  ''');

  // Indexes tuned for startup reads, list switches, and month calendar queries.
  batch.execute(
    'CREATE INDEX idx_task_lists_user ON task_lists(user_id)',
  );
  batch.execute(
    'CREATE INDEX idx_tasks_list_user ON tasks(user_id, task_list_id, is_completed)',
  );
  batch.execute(
    'CREATE INDEX idx_tasks_parent ON tasks(parent_id)',
  );
  batch.execute(
    'CREATE INDEX idx_calendars_user ON calendars(user_id)',
  );
  batch.execute(
    'CREATE INDEX idx_events_user_range ON calendar_events(user_id, start_at, end_at)',
  );
  batch.execute(
    'CREATE INDEX idx_events_calendar ON calendar_events(calendar_id)',
  );
  batch.execute(
    'CREATE INDEX idx_notes_user_status ON notes(user_id, is_trashed, is_archived, is_pinned, updated_at)',
  );
  batch.execute(
    'CREATE INDEX idx_focus_sessions_user_date ON focus_sessions(user_id, completed_at)',
  );
  batch.execute(
    'CREATE INDEX idx_pending_mutations_user ON pending_mutations(user_id, id)',
  );
  batch.execute(
    'CREATE INDEX idx_habits_user ON habits(user_id, is_archived, sort_order)',
  );
  batch.execute(
    'CREATE UNIQUE INDEX idx_habit_logs_habit_date ON habit_logs(habit_id, date_key)',
  );
  batch.execute(
    'CREATE INDEX idx_journal_templates_user_order ON journal_templates(user_id, sort_order, created_at)',
  );
  batch.execute(
    'CREATE INDEX idx_journals_user_date ON journals(user_id, date_key, is_trashed, updated_at)',
  );
  batch.execute(
    'CREATE INDEX idx_habit_logs_user_date ON habit_logs(user_id, date_key)',
  );
  batch.execute(
    'CREATE INDEX idx_trashed_tasks_user ON trashed_tasks(user_id, trashed_at)',
  );

  await batch.commit(noResult: true);
}

Future<void> _upgradeAppDatabaseSchema(
  Database db,
  int oldVersion,
  int newVersion,
) async {
  if (oldVersion < 2) {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS notes (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        title TEXT NOT NULL DEFAULT '',
        content TEXT NOT NULL DEFAULT '',
        checklist_json TEXT NOT NULL DEFAULT '[]',
        tags_json TEXT NOT NULL DEFAULT '[]',
        color TEXT NOT NULL DEFAULT 'none',
        is_pinned INTEGER NOT NULL DEFAULT 0,
        is_archived INTEGER NOT NULL DEFAULT 0,
        is_trashed INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_notes_user_status ON notes(user_id, is_trashed, is_archived, is_pinned, updated_at)',
    );
  }
  if (oldVersion < 3) {
    await db.execute(
      'ALTER TABLE tasks ADD COLUMN recurrence_json TEXT',
    );
  }
  if (oldVersion < 4) {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS focus_sessions (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        task_id TEXT,
        task_title TEXT,
        duration_minutes INTEGER NOT NULL,
        mode TEXT NOT NULL DEFAULT 'focus',
        completed_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_focus_sessions_user_date ON focus_sessions(user_id, completed_at)',
    );
  }
  if (oldVersion < 5) {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pending_mutations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL,
        operation TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        task_list_id TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        retry_count INTEGER NOT NULL DEFAULT 0,
        last_error TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_pending_mutations_user ON pending_mutations(user_id, id)',
    );
  }
  if (oldVersion < 6) {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS habits (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        title TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        icon_key TEXT NOT NULL DEFAULT 'check',
        color_hex TEXT NOT NULL DEFAULT '#4F7CAC',
        frequency TEXT NOT NULL DEFAULT 'daily',
        target_days_json TEXT NOT NULL DEFAULT '[1,2,3,4,5,6,7]',
        target_count INTEGER NOT NULL DEFAULT 1,
        is_archived INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS habit_logs (
        id TEXT PRIMARY KEY,
        habit_id TEXT NOT NULL,
        user_id TEXT NOT NULL,
        date_key TEXT NOT NULL,
        completed_count INTEGER NOT NULL DEFAULT 0,
        is_completed INTEGER NOT NULL DEFAULT 0,
        completed_at TEXT,
        note TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (habit_id) REFERENCES habits(id) ON DELETE CASCADE
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_habits_user ON habits(user_id, is_archived, sort_order)',
    );
    await db.execute(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_habit_logs_habit_date ON habit_logs(habit_id, date_key)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_habit_logs_user_date ON habit_logs(user_id, date_key)',
    );
  }
  if (oldVersion < 7) {
    await db.execute(
      'ALTER TABLE notes ADD COLUMN is_locked INTEGER NOT NULL DEFAULT 0',
    );
  }
  if (oldVersion < 8) {
    await db.execute(
      'ALTER TABLE habits ADD COLUMN weekly_target INTEGER NOT NULL DEFAULT 0',
    );
    await db.execute(
      'ALTER TABLE habits ADD COLUMN reminder_time TEXT',
    );
    await db.execute(
      'ALTER TABLE habit_logs ADD COLUMN is_skipped INTEGER NOT NULL DEFAULT 0',
    );
  }
  if (oldVersion < 9) {
    await db.execute(
      "ALTER TABLE habits ADD COLUMN time_of_day TEXT NOT NULL DEFAULT 'anytime'",
    );
  }
  if (oldVersion < 10) {
    await db.execute(
      "ALTER TABLE habits ADD COLUMN habit_type TEXT NOT NULL DEFAULT 'build'",
    );
    await db.execute(
      "ALTER TABLE habits ADD COLUMN unit TEXT NOT NULL DEFAULT ''",
    );
    await db.execute(
      'ALTER TABLE habits ADD COLUMN step_size INTEGER NOT NULL DEFAULT 1',
    );
    await db.execute(
      "ALTER TABLE habits ADD COLUMN category TEXT NOT NULL DEFAULT ''",
    );
    await db.execute(
      'ALTER TABLE habits ADD COLUMN focus_duration_minutes INTEGER NOT NULL DEFAULT 0',
    );
  }
  if (oldVersion < 11) {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS journal_templates (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        name TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        icon_key TEXT NOT NULL DEFAULT 'book',
        color_hex TEXT NOT NULL DEFAULT '#4F7CAC',
        sections_json TEXT NOT NULL DEFAULT '[]',
        default_tags_json TEXT NOT NULL DEFAULT '[]',
        is_default INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS journals (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        date_key TEXT NOT NULL,
        template_id TEXT,
        template_name TEXT NOT NULL DEFAULT '',
        title TEXT NOT NULL DEFAULT '',
        content TEXT NOT NULL DEFAULT '',
        sections_json TEXT NOT NULL DEFAULT '[]',
        mood TEXT NOT NULL DEFAULT 'none',
        tags_json TEXT NOT NULL DEFAULT '[]',
        color TEXT NOT NULL DEFAULT 'none',
        is_pinned INTEGER NOT NULL DEFAULT 0,
        is_locked INTEGER NOT NULL DEFAULT 0,
        is_trashed INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_journal_templates_user_order ON journal_templates(user_id, sort_order, created_at)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_journals_user_date ON journals(user_id, date_key, is_trashed, updated_at)',
    );
  }
  if (oldVersion < 12) {
    await db.execute(
      "ALTER TABLE tasks ADD COLUMN status TEXT NOT NULL DEFAULT 'todo'",
    );
  }
  if (oldVersion < 13) {
    await db.execute('ALTER TABLE notes ADD COLUMN trashed_at TEXT');
    await db.execute(
      'UPDATE notes SET trashed_at = updated_at WHERE is_trashed = 1 AND trashed_at IS NULL',
    );
    await db.execute('ALTER TABLE journals ADD COLUMN trashed_at TEXT');
    await db.execute(
      'UPDATE journals SET trashed_at = updated_at WHERE is_trashed = 1 AND trashed_at IS NULL',
    );
    await db.execute(
      'ALTER TABLE habits ADD COLUMN is_trashed INTEGER NOT NULL DEFAULT 0',
    );
    await db.execute('ALTER TABLE habits ADD COLUMN trashed_at TEXT');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS trashed_tasks (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        task_list_id TEXT NOT NULL,
        task_list_title TEXT NOT NULL DEFAULT '',
        title TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        trashed_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_trashed_tasks_user ON trashed_tasks(user_id, trashed_at)',
    );
  }
  if (oldVersion < 14) {
    await db.execute('ALTER TABLE habits ADD COLUMN start_date TEXT');
    await db.execute(
      "ALTER TABLE habits ADD COLUMN end_mode TEXT NOT NULL DEFAULT 'none'",
    );
    await db.execute('ALTER TABLE habits ADD COLUMN end_date TEXT');
    await db.execute('ALTER TABLE habits ADD COLUMN end_repetitions INTEGER');
  }
  if (oldVersion < 15) {
    await db.execute('ALTER TABLE pending_mutations ADD COLUMN mutation_id TEXT');
    await db.execute(
      "ALTER TABLE pending_mutations ADD COLUMN status TEXT NOT NULL DEFAULT 'pending'",
    );
    await db.execute('ALTER TABLE pending_mutations ADD COLUMN next_retry_at TEXT');
  }
  if (oldVersion < 16) {
    await db.execute(
      'ALTER TABLE task_lists ADD COLUMN is_archived INTEGER NOT NULL DEFAULT 0',
    );
  }
  if (oldVersion < 17) {
    final columns = await db.rawQuery("PRAGMA table_info('task_lists')");
    final hasIcon = columns.any((c) => c['name'] == 'icon');
    if (!hasIcon) {
      await db.execute(
        'ALTER TABLE task_lists ADD COLUMN icon TEXT',
      );
    }
  }
}
