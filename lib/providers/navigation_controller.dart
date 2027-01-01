import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/nav_tab.dart';

/// Persists bottom navigation bar configuration:
/// - [AppNavTab.home] is always pinned leftmost (index 0).
/// - All other tabs are freely reorderable.
/// - [AppNavTab.focus] and [AppNavTab.journal] are optional and disabled by default.
class NavigationController extends ChangeNotifier {
  static const String _prefTabOrderKey = 'nav_tab_order_v1';
  static const String _prefShowFocusKey = 'nav_show_focus_v1';
  static const String _prefShowJournalKey = 'nav_show_journal_v1';
  static const String _prefShowLabelsKey = 'nav_show_labels_v1';

  List<AppNavTab> _sortableTabs = List<AppNavTab>.of(
    AppNavTab.defaultSortableOrder,
  );
  bool _showFocusInNavbar = false;
  bool _showJournalInNavbar = false;
  bool _showLabelsInNavbar = false;
  bool _loaded = false;
  AppNavTab? _pendingTab;

  bool get isLoaded => _loaded;
  AppNavTab? get pendingTab => _pendingTab;

  void requestTab(AppNavTab tab) {
    _pendingTab = tab;
    notifyListeners();
  }

  AppNavTab? consumePendingTab() {
    final tab = _pendingTab;
    _pendingTab = null;
    return tab;
  }
  bool get showFocusInNavbar => _showFocusInNavbar;
  bool get showJournalInNavbar => _showJournalInNavbar;
  bool get showLabelsInNavbar => _showLabelsInNavbar;

  bool _isTabVisible(AppNavTab tab) {
    if (tab == AppNavTab.focus) return _showFocusInNavbar;
    if (tab == AppNavTab.journal) return _showJournalInNavbar;
    return true;
  }

  /// Full ordered list of all non-home tabs (including hidden ones).
  List<AppNavTab> get sortableTabs => List<AppNavTab>.unmodifiable(
        _sortableTabs,
      );

  /// Visible non-home tabs in the user's preferred order.
  List<AppNavTab> get visibleSortableTabs => List<AppNavTab>.unmodifiable(
        _sortableTabs.where(_isTabVisible),
      );

  /// Complete ordered list of tabs rendered in the bottom navbar.
  /// [AppNavTab.home] is always pinned at index 0.
  List<AppNavTab> get visibleTabs => List<AppNavTab>.unmodifiable([
        AppNavTab.home,
        ...visibleSortableTabs,
      ]);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final savedOrder = prefs.getStringList(_prefTabOrderKey);
    final savedShowFocus = prefs.getBool(_prefShowFocusKey) ?? false;
    final savedShowJournal = prefs.getBool(_prefShowJournalKey) ?? false;
    final savedShowLabels = prefs.getBool(_prefShowLabelsKey) ?? false;

    final restored = <AppNavTab>[];
    if (savedOrder != null) {
      for (final raw in savedOrder) {
        final tab = AppNavTab.fromName(raw);
        if (tab != null && tab != AppNavTab.home && !restored.contains(tab)) {
          restored.add(tab);
        }
      }
    }
    for (final fallback in AppNavTab.defaultSortableOrder) {
      if (!restored.contains(fallback)) {
        restored.add(fallback);
      }
    }

    _sortableTabs = restored;
    _showFocusInNavbar = savedShowFocus;
    _showJournalInNavbar = savedShowJournal;
    _showLabelsInNavbar = savedShowLabels;
    _loaded = true;
    notifyListeners();
  }

  Future<void> setShowFocusInNavbar(bool value) async {
    if (_showFocusInNavbar == value) return;
    _showFocusInNavbar = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefShowFocusKey, value);
  }

  Future<void> setShowJournalInNavbar(bool value) async {
    if (_showJournalInNavbar == value) return;
    _showJournalInNavbar = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefShowJournalKey, value);
  }

  Future<void> setShowLabelsInNavbar(bool value) async {
    if (_showLabelsInNavbar == value) return;
    _showLabelsInNavbar = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefShowLabelsKey, value);
  }

  /// Reorders tabs within [visibleSortableTabs] while keeping any hidden tabs
  /// ([AppNavTab.focus] / [AppNavTab.journal] when disabled) at their
  /// relative slots.
  ///
  /// Expects [newIndex] already adjusted for removal of [oldIndex]
  /// (matching `ReorderableListView.onReorderItem`).
  Future<void> reorderVisibleSortableTabs(int oldIndex, int newIndex) async {
    final visible = visibleSortableTabs.toList();
    if (oldIndex < 0 || oldIndex >= visible.length) return;
    if (newIndex < 0 || newIndex >= visible.length) return;
    if (oldIndex == newIndex) return;

    final moved = visible.removeAt(oldIndex);
    visible.insert(newIndex, moved);

    // Merge visible order back into _sortableTabs while preserving hidden slots.
    final nextFull = <AppNavTab>[];
    var visibleCursor = 0;
    for (final tab in _sortableTabs) {
      if (!_isTabVisible(tab)) {
        nextFull.add(tab);
      } else {
        nextFull.add(visible[visibleCursor++]);
      }
    }

    _sortableTabs = nextFull;
    notifyListeners();
    await _persistOrder();
  }

  Future<void> resetToDefault() async {
    _sortableTabs = List<AppNavTab>.of(AppNavTab.defaultSortableOrder);
    _showFocusInNavbar = false;
    _showJournalInNavbar = false;
    _showLabelsInNavbar = false;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _prefTabOrderKey,
      _sortableTabs.map((t) => t.name).toList(),
    );
    await prefs.setBool(_prefShowFocusKey, false);
    await prefs.setBool(_prefShowJournalKey, false);
    await prefs.setBool(_prefShowLabelsKey, false);
  }

  Future<void> _persistOrder() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _prefTabOrderKey,
      _sortableTabs.map((t) => t.name).toList(),
    );
  }
}
