import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../providers/focus_controller.dart';
import '../providers/habits_controller.dart';
import '../providers/notes_controller.dart';
import '../providers/tasks_controller.dart';
import '../services/backend_auth_client.dart';
import '../services/background_sync.dart';
import '../services/backup_file_service.dart';
import '../services/backup_service.dart';
import '../theme/app_theme.dart';

/// Dedicated Backup & Restore screen containing the 3 backup options:
/// 1. Cloud Backup (encrypted server backup/restore with re-login action)
/// 2. Export (save `.json` file or copy JSON text to clipboard)
/// 3. Import (pick `.json` file or paste JSON text)
class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  CloudBackupMetadata? _meta;
  List<CloudBackupSnapshot> _history = const [];
  bool _autoBackupEnabled = false;
  bool _loadingMeta = false;
  bool _cloudBusy = false;
  bool _fileBusy = false;
  bool _needsBackendLogin = false;
  String? _cloudError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadAutoBackupPref();
        _loadMetadata();
      }
    });
  }

  Future<void> _loadAutoBackupPref() async {
    final enabled = await isAutoBackupEnabled();
    if (!mounted) return;
    setState(() => _autoBackupEnabled = enabled);
  }

  Future<void> _toggleAutoBackup(bool enabled) async {
    await setAutoBackupEnabled(enabled);
    if (!mounted) return;
    setState(() => _autoBackupEnabled = enabled);
  }

  Future<void> _loadMetadata() async {
    final tasks = context.read<TasksController>();
    if (!tasks.isBackendAuthEnabled || !tasks.isSignedIn || tasks.isLocalGuest) {
      return;
    }
    setState(() {
      _loadingMeta = true;
      _cloudError = null;
      _needsBackendLogin = false;
    });
    try {
      final meta = await tasks.getCloudBackupMetadata();
      List<CloudBackupSnapshot> history = const [];
      try {
        history = await tasks.listCloudBackupHistory();
      } catch (_) {
        // Older backend versions may not expose /history yet.
      }
      if (!mounted) return;
      setState(() {
        _meta = meta;
        _history = history;
        _loadingMeta = false;
      });
    } on BackendAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _cloudError = e.message;
        _needsBackendLogin = e.isReauthRequired || e.code == 'UNAUTHORIZED';
        _loadingMeta = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _cloudError = e.toString();
        _loadingMeta = false;
      });
    }
  }

  Future<void> _reloginBackend() async {
    final tasks = context.read<TasksController>();
    if (_cloudBusy) return;
    setState(() => _cloudBusy = true);
    try {
      final ok = await tasks.signIn();
      if (!mounted) return;
      if (ok) {
        await _loadMetadata();
      } else if (tasks.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tasks.errorMessage!)),
        );
      }
    } finally {
      if (mounted) setState(() => _cloudBusy = false);
    }
  }

  Future<void> _uploadCloud() async {
    final l10n = AppLocalizations.of(context);
    final tasks = context.read<TasksController>();
    final uid = tasks.currentUserId;
    if (uid == null || _cloudBusy) return;
    setState(() => _cloudBusy = true);
    try {
      final workspace = await _fetchWorkspaceBackupBestEffort(tasks);
      final payloadJson = await BackupService().exportBackupJson(
        uid,
        workspace: workspace,
      );
      final parsed = BackupService.parseAndValidateBackupJson(uid, payloadJson);
      final meta = await tasks.uploadCloudBackup(
        payloadJson: payloadJson,
        version: BackupService.formatVersion,
        notesCount: parsed.notes.length,
        focusSessionsCount: parsed.focusSessions.length,
        habitsCount: parsed.habits.length,
        journalsCount: parsed.journals.length,
      );
      if (!mounted) return;
      setState(() {
        _meta = meta;
        _cloudError = null;
        _needsBackendLogin = false;
      });
      try {
        final history = await tasks.listCloudBackupHistory();
        if (mounted) setState(() => _history = history);
      } catch (_) {}
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.cloudBackupUploadSuccess(meta.notesCount, meta.formattedSize),
          ),
        ),
      );
    } on BackendAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _cloudError = e.message;
        _needsBackendLogin = e.isReauthRequired || e.code == 'UNAUTHORIZED';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.cloudBackupUploadFailed(e.message))),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.cloudBackupUploadFailed('$e'))),
      );
    } finally {
      if (mounted) setState(() => _cloudBusy = false);
    }
  }

  Future<void> _restoreSnapshot(CloudBackupSnapshot snapshot) async {
    final l10n = AppLocalizations.of(context);
    final tasks = context.read<TasksController>();
    final uid = tasks.currentUserId;
    if (uid == null || _cloudBusy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.cloudBackupRestoreTitle),
        content: Text(l10n.cloudBackupRestoreMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.cloudBackupActionRestore),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _cloudBusy = true);
    try {
      final data = await tasks.downloadCloudBackupSnapshot(snapshot.id);
      final result = await BackupService().importBackupJson(uid, data.payload);
      await _restoreWorkspaceBackupBestEffort(tasks, uid, data.payload);
      if (!mounted) return;
      await context.read<NotesController>().reload(userId: uid);
      if (!mounted) return;
      await context.read<HabitsController>().reload(userId: uid);
      if (!mounted) return;
      await context.read<FocusController>().refreshStats();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.cloudBackupRestoreSuccess(
              result.notesCount,
              result.focusSessionsCount,
            ),
          ),
        ),
      );
    } on BackendAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.cloudBackupRestoreFailed(e.message))),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.cloudBackupRestoreFailed('$e'))),
      );
    } finally {
      if (mounted) setState(() => _cloudBusy = false);
    }
  }

  Future<void> _restoreCloud() async {
    final l10n = AppLocalizations.of(context);
    final tasks = context.read<TasksController>();
    final uid = tasks.currentUserId;
    if (uid == null || _cloudBusy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.cloudBackupRestoreTitle),
        content: Text(l10n.cloudBackupRestoreMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.cloudBackupActionRestore),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _cloudBusy = true);
    try {
      final data = await tasks.downloadCloudBackup();
      final result = await BackupService().importBackupJson(uid, data.payload);
      await _restoreWorkspaceBackupBestEffort(tasks, uid, data.payload);
      if (!mounted) return;
      setState(() {
        _meta = data.metadata;
        _cloudError = null;
        _needsBackendLogin = false;
      });
      await context.read<NotesController>().reload(userId: uid);
      if (!mounted) return;
      await context.read<HabitsController>().reload(userId: uid);
      if (!mounted) return;
      await context.read<FocusController>().refreshStats();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.cloudBackupRestoreSuccess(
              result.notesCount,
              result.focusSessionsCount,
            ),
          ),
        ),
      );
    } on BackendAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _cloudError = e.message;
        _needsBackendLogin = e.isReauthRequired || e.code == 'UNAUTHORIZED';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.cloudBackupRestoreFailed(e.message))),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.cloudBackupRestoreFailed('$e'))),
      );
    } finally {
      if (mounted) setState(() => _cloudBusy = false);
    }
  }

  Future<void> _deleteCloud() async {
    final l10n = AppLocalizations.of(context);
    final tasks = context.read<TasksController>();
    if (_cloudBusy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.cloudBackupDeleteTitle),
        content: Text(l10n.cloudBackupDeleteMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.palette.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _cloudBusy = true);
    try {
      await tasks.deleteCloudBackup();
      if (!mounted) return;
      setState(() => _meta = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.cloudBackupDeleteSuccess)),
      );
    } on BackendAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _cloudError = e.message;
        _needsBackendLogin = e.isReauthRequired || e.code == 'UNAUTHORIZED';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.cloudBackupDeleteFailed(e.message))),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.cloudBackupDeleteFailed('$e'))),
      );
    } finally {
      if (mounted) setState(() => _cloudBusy = false);
    }
  }

  Future<Map<String, Object?>?> _fetchWorkspaceBackupBestEffort(
    TasksController tasks,
  ) async {
    try {
      return await tasks.downloadWorkspaceBackup();
    } catch (_) {
      return null;
    }
  }

  Future<void> _restoreWorkspaceBackupBestEffort(
    TasksController tasks,
    String uid,
    String rawPayload,
  ) async {
    if (!tasks.isBackendAuthEnabled || !tasks.isSignedIn || tasks.isLocalGuest) {
      return;
    }
    try {
      final parsed = BackupService.parseAndValidateBackupJson(uid, rawPayload);
      final workspace = parsed.workspace;
      if (workspace != null && workspace.isNotEmpty) {
        await tasks.restoreWorkspaceBackup(workspace);
      }
    } catch (_) {
      // Keep local restore successful even if workspace restore is unavailable.
    }
  }

  Future<void> _exportToFile() async {
    final l10n = AppLocalizations.of(context);
    final tasks = context.read<TasksController>();
    final uid = tasks.currentUserId;
    if (uid == null || _fileBusy) return;
    setState(() => _fileBusy = true);
    try {
      final workspace = await _fetchWorkspaceBackupBestEffort(tasks);
      final jsonStr = await BackupService().exportBackupJson(
        uid,
        workspace: workspace,
      );
      final stamp = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final saved = await BackupFileService.saveBackupFile(
        fileName: 'hihuu-backup-$stamp.json',
        content: jsonStr,
      );
      if (!mounted || !saved) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.backupSaveSuccess)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.backupSaveFailed('$e'))),
      );
    } finally {
      if (mounted) setState(() => _fileBusy = false);
    }
  }

  Future<void> _exportToClipboard() async {
    final l10n = AppLocalizations.of(context);
    final tasks = context.read<TasksController>();
    final uid = tasks.currentUserId;
    if (uid == null || _fileBusy) return;
    final workspace = await _fetchWorkspaceBackupBestEffort(tasks);
    final jsonStr = await BackupService().exportBackupJson(
      uid,
      workspace: workspace,
    );
    await Clipboard.setData(ClipboardData(text: jsonStr));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.settingsExportBackupCopied)),
    );
  }

  Future<void> _runImportPayload(String raw) async {
    final l10n = AppLocalizations.of(context);
    final tasks = context.read<TasksController>();
    final uid = tasks.currentUserId;
    if (uid == null) return;
    try {
      final result = await BackupService().importBackupJson(uid, raw);
      await _restoreWorkspaceBackupBestEffort(tasks, uid, raw);
      if (!mounted) return;
      await context.read<NotesController>().reload(userId: uid);
      if (!mounted) return;
      await context.read<HabitsController>().reload(userId: uid);
      if (!mounted) return;
      await context.read<FocusController>().refreshStats();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.settingsImportSuccess(
              result.notesCount,
              result.focusSessionsCount,
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.settingsImportFailed('$e'))),
      );
    }
  }

  Future<void> _importFromFile() async {
    if (_fileBusy) return;
    setState(() => _fileBusy = true);
    try {
      final raw = await BackupFileService.pickBackupFile();
      if (!mounted || raw == null || raw.trim().isEmpty) return;
      await _runImportPayload(raw);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).backupReadFailed('$e')),
        ),
      );
    } finally {
      if (mounted) setState(() => _fileBusy = false);
    }
  }

  Future<void> _importFromTextDialog() async {
    final l10n = AppLocalizations.of(context);
    final ctrl = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.settingsImportDialogTitle),
        content: TextField(
          controller: ctrl,
          maxLines: 6,
          decoration: InputDecoration(
            hintText: l10n.settingsImportDialogHint,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: Text(l10n.settingsImportAction),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (raw == null || raw.isEmpty || !mounted) return;
    await _runImportPayload(raw);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final l10n = AppLocalizations.of(context);
    final tasks = context.watch<TasksController>();

    final meta = _meta;
    final String cloudSubtitle;
    if (!tasks.isBackendAuthEnabled) {
      cloudSubtitle = l10n.cloudBackupNotConfigured;
    } else if (_loadingMeta) {
      cloudSubtitle = l10n.cloudBackupChecking;
    } else if (_cloudError != null) {
      cloudSubtitle = _cloudError!;
    } else if (meta != null) {
      final localTime =
          DateFormat('d MMM, HH:mm').format(meta.updatedAt.toLocal());
      cloudSubtitle = l10n.cloudBackupLastMeta(
        localTime,
        meta.notesCount,
        meta.formattedSize,
      );
    } else {
      cloudSubtitle = l10n.cloudBackupEmpty;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.backupRestoreTitle),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          MediaQuery.paddingOf(context).bottom + 24,
        ),
        children: [
          // 1. Backup Cloud
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
            child: Text(
              l10n.cloudBackupTitle,
              style: theme.textTheme.labelSmall,
            ),
          ),
          Container(
            decoration: shape.cardDecoration(palette),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ListTile(
                  leading: _BackupIconBadge(
                    icon: !tasks.isBackendAuthEnabled
                        ? LucideIcons.cloudOff
                        : _needsBackendLogin
                            ? LucideIcons.refreshCw
                            : LucideIcons.cloudCheck,
                    color: _needsBackendLogin
                        ? palette.warning
                        : meta != null
                            ? palette.accent
                            : palette.textSecondary,
                  ),
                  title: Text(l10n.cloudBackupTitle),
                  subtitle: Text(
                    cloudSubtitle,
                    style: _cloudError != null
                        ? TextStyle(
                            color: _needsBackendLogin
                                ? palette.warning
                                : palette.danger,
                          )
                        : null,
                  ),
                  trailing: _cloudBusy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : tasks.isBackendAuthEnabled
                          ? IconButton(
                              tooltip: l10n.cloudBackupRefreshTooltip,
                              icon: Icon(
                                LucideIcons.refreshCw,
                                size: 19,
                                color: palette.textSecondary,
                              ),
                              onPressed: _loadingMeta ? null : _loadMetadata,
                            )
                          : null,
                ),
                if (tasks.isBackendAuthEnabled)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (_needsBackendLogin || tasks.needsReauth)
                          FilledButton.icon(
                            onPressed: _cloudBusy ? null : _reloginBackend,
                            icon: const Icon(LucideIcons.logIn, size: 16),
                            label: Text(
                              l10n.backupSignInAgain,
                            ),
                          ),
                        FilledButton.tonalIcon(
                          onPressed: _cloudBusy ? null : _uploadCloud,
                          icon: const Icon(LucideIcons.cloudUpload, size: 16),
                          label: Text(l10n.cloudBackupActionBackup),
                        ),
                        OutlinedButton.icon(
                          onPressed: (_cloudBusy || meta == null)
                              ? null
                              : _restoreCloud,
                          icon: const Icon(
                            LucideIcons.cloudDownload,
                            size: 16,
                          ),
                          label: Text(l10n.cloudBackupActionRestore),
                        ),
                        if (meta != null)
                          TextButton.icon(
                            onPressed: _cloudBusy ? null : _deleteCloud,
                            icon: Icon(
                              LucideIcons.trash2,
                              size: 16,
                              color: palette.danger,
                            ),
                            label: Text(
                              l10n.commonDelete,
                              style: TextStyle(color: palette.danger),
                            ),
                          ),
                      ],
                    ),
                  ),
                if (tasks.isBackendAuthEnabled && !tasks.isLocalGuest) ...[
                  Divider(height: 1, color: palette.hairline),
                  SwitchListTile.adaptive(
                    value: _autoBackupEnabled,
                    onChanged: _toggleAutoBackup,
                    title: Text(l10n.backupAutoDailyTitle),
                    subtitle: Text(l10n.backupAutoDailySubtitle),
                  ),
                  if (_history.isNotEmpty) ...[
                    Divider(height: 1, color: palette.hairline),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                      child: Text(
                        l10n.backupHistoryTitle,
                        style: theme.textTheme.labelSmall,
                      ),
                    ),
                    for (final snap in _history)
                      ListTile(
                        dense: true,
                        leading: Icon(
                          LucideIcons.history,
                          size: 18,
                          color: palette.textSecondary,
                        ),
                        title: Text(
                          DateFormat(
                            'd MMM y, HH:mm',
                            Localizations.localeOf(context).toLanguageTag(),
                          ).format(snap.metadata.updatedAt.toLocal()),
                        ),
                        subtitle: Text(
                          l10n.backupHistoryItemMeta(
                            snap.metadata.notesCount,
                            snap.metadata.habitsCount,
                            snap.metadata.formattedSize,
                          ),
                        ),
                        trailing: TextButton(
                          onPressed: _cloudBusy
                              ? null
                              : () => _restoreSnapshot(snap),
                          child: Text(l10n.cloudBackupActionRestore),
                        ),
                      ),
                  ],
                ],
              ],
            ),
          ),

          const SizedBox(height: 20),

          // 2. Export
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(
              l10n.backupExportSection,
              style: theme.textTheme.labelSmall,
            ),
          ),
          Container(
            decoration: shape.cardDecoration(palette),
            child: Column(
              children: [
                ListTile(
                  leading: _BackupIconBadge(
                    icon: LucideIcons.download,
                    color: palette.accent,
                  ),
                  title: Text(
                    l10n.backupExportFileTitle,
                  ),
                  subtitle: Text(
                    l10n.backupExportFileSubtitle,
                  ),
                  trailing: Icon(
                    LucideIcons.chevronRight,
                    color: palette.textMuted,
                    size: 20,
                  ),
                  onTap: _fileBusy ? null : _exportToFile,
                ),
                Divider(height: 1, color: palette.hairline, indent: 68),
                ListTile(
                  leading: _BackupIconBadge(
                    icon: LucideIcons.copy,
                    color: palette.textSecondary,
                  ),
                  title: Text(l10n.settingsExportBackupTitle),
                  subtitle: Text(l10n.settingsExportBackupSubtitle),
                  trailing: Icon(
                    LucideIcons.chevronRight,
                    color: palette.textMuted,
                    size: 20,
                  ),
                  onTap: _fileBusy ? null : _exportToClipboard,
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // 3. Import
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(
              l10n.backupImportSection,
              style: theme.textTheme.labelSmall,
            ),
          ),
          Container(
            decoration: shape.cardDecoration(palette),
            child: Column(
              children: [
                ListTile(
                  leading: _BackupIconBadge(
                    icon: LucideIcons.folderOpen,
                    color: palette.accent,
                  ),
                  title: Text(
                    l10n.backupImportFileTitle,
                  ),
                  subtitle: Text(
                    l10n.backupImportFileSubtitle,
                  ),
                  trailing: Icon(
                    LucideIcons.chevronRight,
                    color: palette.textMuted,
                    size: 20,
                  ),
                  onTap: _fileBusy ? null : _importFromFile,
                ),
                Divider(height: 1, color: palette.hairline, indent: 68),
                ListTile(
                  leading: _BackupIconBadge(
                    icon: LucideIcons.clipboardPaste,
                    color: palette.textSecondary,
                  ),
                  title: Text(l10n.settingsImportBackupTitle),
                  subtitle: Text(l10n.settingsImportBackupSubtitle),
                  trailing: Icon(
                    LucideIcons.chevronRight,
                    color: palette.textMuted,
                    size: 20,
                  ),
                  onTap: _fileBusy ? null : _importFromTextDialog,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BackupIconBadge extends StatelessWidget {
  const _BackupIconBadge({
    required this.icon,
    required this.color,
  });

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 19, color: color),
    );
  }
}
