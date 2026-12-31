---
name: horizontal-scroll-edge-fade
description: Ensures every horizontal scrollable (ListView, SingleChildScrollView, ReorderableListView with Axis.horizontal) uses dynamic left/right edge fade gradients when hidden overflow content exists, and defines best practices for subtle freeform/mesh gradients. Use whenever creating or editing horizontal scroll views or ambient gradient cards/headers in hihuu-app.
---

# Horizontal Scroll Edge Fade & Freeform Gradients

## Rule: Horizontal Scrollables Always Have Dynamic Edge Fades

Whenever adding, modifying, or reviewing a horizontal scrollable (`scrollDirection: Axis.horizontal`) in `hihuu-app`:

1. **Wrap it with `HorizontalScrollEdgeFade`** (`lib/widgets/horizontal_scroll_edge_fade.dart`):
   ```dart
   HorizontalScrollEdgeFade(
     child: ListView(
       scrollDirection: Axis.horizontal,
       children: [...],
     ),
   )
   ```
   - Never leave a horizontal `ListView`, `ListView.separated`, `SingleChildScrollView`, or `ReorderableListView` without edge fades—hard-clipped items look broken and hide scroll affordance.
2. **Use `ShaderMask` with `BlendMode.dstIn`** (never opaque solid-color overlay boxes):
   - Solid overlays break over gradients, cards, dialogs, and bottom sheets.
   - `dstIn` fades cleanly over any background.
3. **Only show the fade on edges that actually have hidden content**:
   - Left fade only when `metrics.pixels > edgeTolerance`.
   - Right fade only when `metrics.pixels < metrics.maxScrollExtent - edgeTolerance`.
   - Listen to both `ScrollNotification` and `ScrollMetricsNotification` (`depth == 0`) so the right fade appears on initial layout before the user scrolls.
   - Bypass `ShaderMask` completely when neither fade is active (zero extra layer overhead).
4. **Checklist before finishing any UI change**:
   - Search for `Axis.horizontal` in `lib/` (or touched files) and verify every instance is wrapped in `HorizontalScrollEdgeFade`.
   - For tight icon/swatch strips use `fadeWidth: 20`; for wider chip rows/lists use the default `fadeWidth: 28` (or `24` for kanban boards).

## Rule: Subtle Freeform / Mesh Gradients

When adding ambient freeform gradients to hero cards or headers:

1. **Reuse `FreeformGradientBackdrop`** (`lib/widgets/freeform_gradient_backdrop.dart`).
2. Prefer **layered asymmetric `RadialGradient` blobs** inside `CustomPaint` + `IgnorePointer` + `RepaintBoundary` over heavy real-time `BackdropFilter` blurs for smooth 60/120fps performance.
3. Always adapt opacity to theme brightness (light mode airier, dark mode slightly richer) and keep opacity low so foreground text retains strong contrast.
4. Match `borderRadius` to the parent card's radius via `ClipRRect`.
5. Only use color tokens that actually exist on `AppPalette` (`accent`, `success`, `warning`, `danger`, etc.).
