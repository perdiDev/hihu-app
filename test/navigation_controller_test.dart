import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/models/nav_tab.dart';
import 'package:hihuu/providers/navigation_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('defaults to 5 visible tabs with home pinned and focus disabled',
      () async {
    final controller = NavigationController();
    await controller.load();

    expect(controller.showFocusInNavbar, isFalse);
    expect(controller.showLabelsInNavbar, isFalse);
    expect(controller.visibleTabs, [
      AppNavTab.home,
      AppNavTab.todo,
      AppNavTab.habits,
      AppNavTab.calendar,
      AppNavTab.notes,
    ]);
    expect(controller.visibleTabs.first, AppNavTab.home);
  });

  test('toggling focus on adds it to visibleTabs and persists', () async {
    final controller = NavigationController();
    await controller.load();
    await controller.setShowFocusInNavbar(true);

    expect(controller.showFocusInNavbar, isTrue);
    expect(controller.visibleTabs, hasLength(6));
    expect(controller.visibleTabs, contains(AppNavTab.focus));

    final reloaded = NavigationController();
    await reloaded.load();
    expect(reloaded.showFocusInNavbar, isTrue);
    expect(reloaded.visibleTabs, hasLength(6));
  });

  test('toggling labels on persists across reloads', () async {
    final controller = NavigationController();
    await controller.load();
    expect(controller.showLabelsInNavbar, isFalse);

    await controller.setShowLabelsInNavbar(true);
    expect(controller.showLabelsInNavbar, isTrue);

    final reloaded = NavigationController();
    await reloaded.load();
    expect(reloaded.showLabelsInNavbar, isTrue);
  });

  test('reordering keeps home pinned at index 0 and persists order', () async {
    final controller = NavigationController();
    await controller.load();

    // Move notes (index 3 in visibleSortableTabs) before todo (index 0).
    await controller.reorderVisibleSortableTabs(3, 0);

    expect(controller.visibleTabs, [
      AppNavTab.home,
      AppNavTab.notes,
      AppNavTab.todo,
      AppNavTab.habits,
      AppNavTab.calendar,
    ]);

    final reloaded = NavigationController();
    await reloaded.load();
    expect(reloaded.visibleTabs, [
      AppNavTab.home,
      AppNavTab.notes,
      AppNavTab.todo,
      AppNavTab.habits,
      AppNavTab.calendar,
    ]);
  });

  test('resetToDefault restores default order and disables focus and labels',
      () async {
    final controller = NavigationController();
    await controller.load();
    await controller.setShowFocusInNavbar(true);
    await controller.setShowLabelsInNavbar(true);
    await controller.reorderVisibleSortableTabs(4, 0);

    await controller.resetToDefault();

    expect(controller.showFocusInNavbar, isFalse);
    expect(controller.showLabelsInNavbar, isFalse);
    expect(controller.visibleTabs, [
      AppNavTab.home,
      AppNavTab.todo,
      AppNavTab.habits,
      AppNavTab.calendar,
      AppNavTab.notes,
    ]);
  });
}
