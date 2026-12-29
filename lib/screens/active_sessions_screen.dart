import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/calendar_controller.dart';
import '../providers/tasks_controller.dart';
import '../services/backend_auth_client.dart';
import '../theme/app_theme.dart';

/// Displays active backend sessions across devices and allows revoking
/// individual sessions or signing out from all devices.
class ActiveSessionsScreen extends StatefulWidget {
  const ActiveSessionsScreen({super.key});

  @override
  State<ActiveSessionsScreen> createState() => _ActiveSessionsScreenState();
}

class _ActiveSessionsScreenState extends State<ActiveSessionsScreen> {
  List<BackendSessionInfo> _sessions = const [];
  bool _isLoading = true;
  bool _isMutating = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final tasks = context.read<TasksController>();
      final sessions = await tasks.listActiveSessions();
      if (!mounted) return;
      setState(() {
        _sessions = sessions;
        _isLoading = false;
      });
    } on BackendAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat daftar perangkat: $e';
        _isLoading = false;
      });
    }
  }

  IconData _deviceIcon(String clientType) {
    return switch (clientType) {
      'android' => Icons.phone_android_rounded,
      'ios' => Icons.phone_iphone_rounded,
      'cli' => Icons.terminal_rounded,
      'web' => Icons.language_rounded,
      _ => Icons.devices_other_rounded,
    };
  }

  String _formatTimestamp(DateTime dt) {
    return DateFormat('d MMM y · HH:mm').format(dt.toLocal());
  }

  Future<void> _revokeSession(BackendSessionInfo session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cabut sesi perangkat?'),
        content: Text(
          'Perangkat "${session.displayLabel}" akan otomatis keluar dan perlu login ulang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Cabut'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isMutating = true);
    try {
      await context.read<TasksController>().revokeActiveSession(session.id);
      if (!mounted) return;
      setState(() {
        _sessions = _sessions.where((s) => s.id != session.id).toList();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Sesi "${session.displayLabel}" dicabut.')),
      );
    } on BackendAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mencabut sesi: ${e.message}')),
      );
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  Future<void> _signOutAllDevices() async {
    final palette = context.palette;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari semua perangkat?'),
        content: const Text(
          'Semua sesi aktif (termasuk perangkat ini) akan dicabut dan Anda perlu login ulang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: palette.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Keluar Semua'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isMutating = true);
    final calendar = context.read<CalendarController>();
    final tasks = context.read<TasksController>();
    final navigator = Navigator.of(context);
    calendar.clear();
    await tasks.signOut(allDevices: true);
    if (navigator.canPop()) {
      navigator.popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Perangkat Aktif'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _isLoading || _isMutating ? null : _loadSessions,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _buildBody(theme, palette, shape),
    );
  }

  Widget _buildBody(
    ThemeData theme,
    AppPalette palette,
    AppShapeTokens shape,
  ) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off_rounded,
                size: 40,
                color: palette.textMuted,
              ),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loadSessions,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (_sessions.isEmpty) {
      return Center(
        child: Text(
          'Tidak ada sesi aktif ditemukan.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: palette.textMuted,
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Container(
          decoration: shape.cardDecoration(palette),
          child: Column(
            children: [
              for (var i = 0; i < _sessions.length; i++) ...[
                if (i > 0)
                  Divider(height: 1, color: palette.hairline, indent: 62),
                _SessionTile(
                  session: _sessions[i],
                  icon: _deviceIcon(_sessions[i].clientType),
                  subtitle:
                      'Terakhir aktif ${_formatTimestamp(_sessions[i].lastUsedAt)}',
                  onRevoke: _isMutating || _sessions[i].isCurrent
                      ? null
                      : () => _revokeSession(_sessions[i]),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: palette.danger,
              side: BorderSide(
                color: palette.danger.withValues(alpha: 0.35),
                width: shape.borderWidth,
              ),
              backgroundColor: palette.dangerSurface,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: shape.outlinedBorder(shape.buttonRadius.clamp(2, 24)),
            ),
            onPressed: _isMutating ? null : _signOutAllDevices,
            icon: const Icon(Icons.devices_rounded, size: 18),
            label: const Text('Keluar dari semua perangkat'),
          ),
        ),
      ],
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({
    required this.session,
    required this.icon,
    required this.subtitle,
    this.onRevoke,
  });

  final BackendSessionInfo session;
  final IconData icon;
  final String subtitle;
  final VoidCallback? onRevoke;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: shape.cardDecoration(
              palette,
              radiusOverride: shape.chipRadius.clamp(3, 12),
              colorOverride: session.isCurrent
                  ? palette.accent.withValues(alpha: 0.14)
                  : palette.surfaceSubtle,
              showShadow: false,
            ),
            child: Icon(
              icon,
              size: 19,
              color: session.isCurrent ? palette.accent : palette.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        session.displayLabel,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: palette.textPrimary,
                        ),
                      ),
                    ),
                    if (session.isCurrent) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: palette.success.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(shape.chipRadius),
                        ),
                        child: Text(
                          'Perangkat ini',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: palette.success,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          if (!session.isCurrent)
            TextButton(
              onPressed: onRevoke,
              child: const Text('Cabut'),
            ),
        ],
      ),
    );
  }
}
