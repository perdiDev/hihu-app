import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/calendar_controller.dart';
import '../providers/tasks_controller.dart';
import '../services/backend_auth_client.dart';
import '../services/backend_integrations_client.dart';
import '../services/google_auth_service.dart';
import '../theme/app_theme.dart';

/// Screen for toggling optional external integrations (Google Tasks &
/// Google Calendar). Hihuu continues syncing App <-> CLI and backing up data
/// independently even when both integrations are turned off.
class IntegrationsScreen extends StatefulWidget {
  const IntegrationsScreen({
    super.key,
    this.client,
    this.requestScope,
  });

  final BackendIntegrationsClient? client;

  /// Optional override for requesting incremental Google OAuth scopes when
  /// enabling an integration. Defaults to [GoogleAuthService].
  final Future<bool> Function(String provider)? requestScope;

  @override
  State<IntegrationsScreen> createState() => _IntegrationsScreenState();
}

class _IntegrationsScreenState extends State<IntegrationsScreen> {
  late final BackendIntegrationsClient _client;
  List<BackendIntegrationStatus> _items = const [];
  bool _loading = true;
  bool _needsLogin = false;
  bool _signingIn = false;
  String? _busyProvider;
  String? _error;

  bool _isAuthError(Object error) {
    if (error is StateError && error.message.contains('Belum login')) {
      return true;
    }
    if (error is BackendAuthException) {
      return error.statusCode == 401 ||
          error.code == 'UNAUTHORIZED' ||
          error.isReauthRequired;
    }
    return false;
  }

  String _formatError(Object error) {
    if (error is BackendAuthException) return error.message;
    if (error is StateError) return error.message;
    return error.toString().replaceFirst('Exception: ', '');
  }

  @override
  void initState() {
    super.initState();
    _client = widget.client ?? BackendIntegrationsClient();
    _load();
  }

  Future<void> _load() async {
    if (!_client.isConfigured) {
      setState(() {
        _loading = false;
        _needsLogin = false;
        _error = 'Backend URL belum dikonfigurasi.';
      });
      return;
    }
    final tasks = context.read<TasksController>();
    if (tasks.isLocalGuest || !tasks.isSignedIn || tasks.needsReauth) {
      setState(() {
        _loading = false;
        _needsLogin = true;
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _needsLogin = false;
      _error = null;
    });
    try {
      final list = await _client.listIntegrations();
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      if (_isAuthError(e)) {
        setState(() {
          _needsLogin = true;
          _error = null;
          _loading = false;
        });
        return;
      }
      setState(() {
        _error = _formatError(e);
        _loading = false;
      });
    }
  }

  Future<void> _relogin() async {
    if (_signingIn) return;
    final tasks = context.read<TasksController>();
    setState(() => _signingIn = true);
    try {
      final ok = await tasks.signIn();
      if (!mounted) return;
      if (ok) {
        await _load();
      } else if (tasks.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tasks.errorMessage!)),
        );
      }
    } finally {
      if (mounted) setState(() => _signingIn = false);
    }
  }

  Future<bool> _ensureIntegrationScope(String provider) {
    final override = widget.requestScope;
    if (override != null) {
      return override(provider);
    }
    if (provider == 'google_tasks') {
      return GoogleAuthService().requestTasksScope();
    }
    if (provider == 'google_calendar') {
      return GoogleAuthService().requestCalendarScope();
    }
    return Future.value(true);
  }

  Future<void> _toggle(BackendIntegrationStatus item, bool nextEnabled) async {
    if (!nextEnabled) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Putuskan ${item.displayName}?'),
          content: Text(
            'Data task dan kalender yang sudah ada di Hihuu tetap aman dan '
            'tetap tersinkron antar aplikasi dan CLI. Hanya sinkronisasi '
            'dengan ${item.displayName} yang dihentikan.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Putuskan'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    setState(() => _busyProvider = item.provider);
    try {
      if (nextEnabled) {
        final granted = await _ensureIntegrationScope(item.provider);
        if (!granted) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Izin ${item.displayName} dibatalkan.'),
            ),
          );
          return;
        }
      }

      final updated = await _client.setEnabled(item.provider, nextEnabled);
      if (!mounted) return;
      setState(() {
        _items = _items
            .map((e) => e.provider == item.provider ? updated : e)
            .toList();
      });
      if (nextEnabled) {
        await _syncNow(updated);
      }
    } catch (e) {
      if (!mounted) return;
      if (_isAuthError(e)) {
        setState(() => _needsLogin = true);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_formatError(e))),
      );
    } finally {
      if (mounted) setState(() => _busyProvider = null);
    }
  }

  Future<void> _syncNow(BackendIntegrationStatus item) async {
    setState(() => _busyProvider = item.provider);
    try {
      final result = await _client.syncNow(item.provider);
      if (!mounted) return;
      final msg = result.synced
          ? '${item.displayName} tersinkron (+${result.pulled} / -${result.deleted})'
          : '${item.displayName} belum aktif.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

      if (result.synced) {
        if (item.provider == 'google_tasks') {
          await context.read<TasksController>().refreshAll(silent: true);
        } else if (item.provider == 'google_calendar') {
          await context.read<CalendarController>().refresh(silent: true);
        }
      }
      await _load();
    } catch (e) {
      if (!mounted) return;
      if (_isAuthError(e)) {
        setState(() => _needsLogin = true);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_formatError(e))),
      );
    } finally {
      if (mounted) setState(() => _busyProvider = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Integrasi'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _loading ? null : _load,
            icon: const Icon(LucideIcons.refreshCw, size: 18),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.hairline),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(LucideIcons.sparkles, color: palette.accent, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Hihuu berjalan independen dengan sync realtime antar '
                    'aplikasi & CLI serta backup sendiri. Google Tasks dan '
                    'Google Calendar bersifat opsional.',
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_needsLogin)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: palette.hairline),
              ),
              child: Column(
                children: [
                  Icon(LucideIcons.logIn, color: palette.accent, size: 28),
                  const SizedBox(height: 12),
                  Text(
                    'Sesi backend belum aktif',
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Masuk dengan Google untuk mengelola integrasi Google Tasks '
                    '& Google Calendar. Data lokal Hihuu kamu tetap aman.',
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 13,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _signingIn ? null : _relogin,
                    icon: _signingIn
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(LucideIcons.logIn, size: 16),
                    label: Text(
                      _signingIn ? 'Menghubungkan...' : 'Masuk dengan Google',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _signingIn ? null : _load,
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            )
          else if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(
                children: [
                  Text(_error!, style: TextStyle(color: palette.textSecondary)),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _load,
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            )
          else
            ..._items.map((item) => _buildIntegrationCard(context, item)),
        ],
      ),
    );
  }

  Widget _buildIntegrationCard(
    BuildContext context,
    BackendIntegrationStatus item,
  ) {
    final palette = context.palette;
    final isBusy = _busyProvider == item.provider;
    final isTasks = item.provider == 'google_tasks';
    final icon = isTasks ? LucideIcons.checkSquare : LucideIcons.calendar;
    final lastSyncedLabel = item.lastSyncedAt != null
        ? 'Terakhir sync: ${DateFormat('dd MMM HH:mm').format(item.lastSyncedAt!)}'
        : 'Belum pernah sync';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: palette.accent, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.displayName,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.enabled ? lastSyncedLabel : 'Nonaktif (opsional)',
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (isBusy)
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Switch(
                  value: item.enabled,
                  onChanged: (val) => _toggle(item, val),
                ),
            ],
          ),
          if (item.lastError != null && item.lastError!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Error: ${item.lastError}',
              style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.error),
            ),
          ],
          if (item.enabled) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: isBusy ? null : () => _syncNow(item),
                icon: const Icon(LucideIcons.refreshCw, size: 15),
                label: const Text('Sync Sekarang'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
