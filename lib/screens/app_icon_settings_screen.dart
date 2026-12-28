import 'package:material_ui/material_ui.dart';
import '../services/app_icon_service.dart';
import '../theme/app_theme.dart';

class AppIconSettingsScreen extends StatefulWidget {
  const AppIconSettingsScreen({super.key});

  @override
  State<AppIconSettingsScreen> createState() => _AppIconSettingsScreenState();
}

class _AppIconSettingsScreenState extends State<AppIconSettingsScreen> {
  String _selectedKey = AppIconService.defaultKey;
  bool _loading = true;
  bool _applying = false;

  @override
  void initState() {
    super.initState();
    _loadCurrentIcon();
  }

  Future<void> _loadCurrentIcon() async {
    final current = await AppIconService.getCurrentIcon();
    if (!mounted) return;
    setState(() {
      _selectedKey = current;
      _loading = false;
    });
  }

  Future<void> _applyIcon(AppIconOption option) async {
    if (_applying || option.key == _selectedKey) return;
    setState(() => _applying = true);
    final ok = await AppIconService.setIcon(option.key);
    if (!mounted) return;
    setState(() {
      if (ok) _selectedKey = option.key;
      _applying = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Icon aplikasi diganti ke "${option.label}". Launcher mungkin butuh beberapa detik untuk memperbarui.'
              : 'Gagal mengganti icon aplikasi.',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;

    return Scaffold(
      appBar: AppBar(
        title: const Text('App Icon'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                Text(
                  'Pilih icon aplikasi favoritmu. Perubahan akan diterapkan ke layar utama setelah launcher memperbarui icon.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.textMuted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.78,
                  ),
                  itemCount: AppIconService.options.length,
                  itemBuilder: (context, index) {
                    final option = AppIconService.options[index];
                    final isSelected = option.key == _selectedKey;

                    return Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: _applying ? null : () => _applyIcon(option),
                        borderRadius: BorderRadius.circular(shape.cardRadius),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.all(8),
                          decoration: shape.cardDecoration(
                            palette,
                            borderColorOverride: isSelected
                                ? palette.accent
                                : palette.hairline,
                            showShadow: isSelected,
                          ),
                          child: Column(
                            children: [
                              Expanded(
                                child: Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(14),
                                      child: Image.asset(
                                        option.assetPath,
                                        width: double.infinity,
                                        height: double.infinity,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    if (isSelected)
                                      Positioned(
                                        top: 6,
                                        right: 6,
                                        child: Container(
                                          width: 22,
                                          height: 22,
                                          decoration: BoxDecoration(
                                            color: palette.accent,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 1.5,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.check_rounded,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                option.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: isSelected
                                      ? palette.accent
                                      : palette.textPrimary,
                                  fontSize: 11.5,
                                ),
                              ),
                              Text(
                                option.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: palette.textMuted,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
    );
  }
}
