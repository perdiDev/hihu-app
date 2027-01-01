import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Curated icon options for task lists, keyed by stable strings persisted in
/// SQLite and the backend `task_lists.icon` column.
const List<({String key, IconData icon})> kTaskListIcons = [
  (key: 'list', icon: LucideIcons.list),
  (key: 'briefcase', icon: LucideIcons.briefcase),
  (key: 'home', icon: LucideIcons.house),
  (key: 'shopping_cart', icon: LucideIcons.shoppingCart),
  (key: 'heart', icon: LucideIcons.heart),
  (key: 'star', icon: LucideIcons.star),
  (key: 'book', icon: LucideIcons.bookOpen),
  (key: 'dumbbell', icon: LucideIcons.dumbbell),
  (key: 'graduation_cap', icon: LucideIcons.graduationCap),
  (key: 'plane', icon: LucideIcons.plane),
  (key: 'wallet', icon: LucideIcons.wallet),
  (key: 'code', icon: LucideIcons.code),
  (key: 'calendar', icon: LucideIcons.calendar),
  (key: 'lightbulb', icon: LucideIcons.lightbulb),
  (key: 'music', icon: LucideIcons.music),
  (key: 'camera', icon: LucideIcons.camera),
  (key: 'gamepad', icon: LucideIcons.gamepad2),
  (key: 'coffee', icon: LucideIcons.coffee),
  (key: 'leaf', icon: LucideIcons.leaf),
  (key: 'wrench', icon: LucideIcons.wrench),
];

/// Resolves a stored task list icon key to its [IconData], falling back to
/// [LucideIcons.list] when unset or unrecognized.
IconData taskListIconForKey(String? key) {
  if (key == null || key.isEmpty) return LucideIcons.list;
  for (final option in kTaskListIcons) {
    if (option.key == key) return option.icon;
  }
  return LucideIcons.list;
}
