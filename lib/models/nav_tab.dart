/// Top-level destinations supported by the bottom navigation bar.
///
/// [home] (Beranda) is always pinned at index 0. All other tabs can be
/// reordered in Settings, and [focus] can be toggled on or off (default off).
enum AppNavTab {
  home,
  todo,
  habits,
  calendar,
  notes,
  focus;

  /// Default ordering for all non-home (sortable) tabs.
  static const List<AppNavTab> defaultSortableOrder = [
    AppNavTab.todo,
    AppNavTab.habits,
    AppNavTab.calendar,
    AppNavTab.notes,
    AppNavTab.focus,
  ];

  static AppNavTab? fromName(String? name) {
    if (name == null || name.isEmpty) return null;
    for (final tab in AppNavTab.values) {
      if (tab.name == name) return tab;
    }
    return null;
  }
}
