---
name: anti-slop-ui-design
description: >-
  Guides intentional, modern, high-craft UI design and prevents generic
  "AI slop" aesthetics across Flutter and mobile/web interfaces. Use when
  designing, building, refactoring, or polishing screens, components, themes,
  or visual layouts.
---

# Anti-Slop UI Design

A practical design system and review workflow for shipping calm, modern,
high-craft UI that looks intentionally designed by a senior product designer
rather than generated from default framework templates.

For the full audit checklist and concrete before/after anti-patterns, read
[anti-slop-checklist.md](./references/anti-slop-checklist.md).

## Core Principles

1. **Neutral Foundation, Single Accent**: Build the canvas, cards, borders, and
   text from a disciplined warm-neutral or cool-neutral scale. Reserve the
   brand/user accent color for active states, primary CTAs, and completion
   indicators—never wash the entire screen in pastel seed tints.
2. **Surface Hierarchy Over Shadows**: Separate layers with subtle luminance
   steps and 1px hairline borders (`alpha: 0.08–0.14` in dark mode, warm stone
   in light mode) instead of heavy drop shadows or glowing neon outlines.
3. **Typography Carries the Brand**:
   - Tighten tracking slightly on headlines (`-0.4` to `-0.8`).
   - Use uppercase, letter-spaced micro-labels (`11px`, `+0.7` to `+0.9`) for
     grouped section headers.
   - Apply `FontFeature.tabularFigures()` to counters, percentages, dates, and
     sync timestamps so numbers never jitter.
   - Maintain a maximum of 3 text tones per surface (primary, secondary, muted).
4. **One Signal Per Attribute**: Never triple-encode state. For example, show
   task priority with a colored circular checkbox ring and a quiet dot or text
   tag—not a side bar + colored checkbox + bright pill badge all at once.
5. **Strict Spacing & Radius Rhythm**:
   - Spacing grid: `4 / 8 / 12 / 16 / 20 / 24 / 32`.
   - Radius scale: `8` (micro tags), `12` (inputs, buttons), `14–16` (cards,
     grouped sections), `24` (bottom sheets, hero frames).
   - Keep inner radius smaller than outer radius (`r_inner = r_outer - padding`).
6. **Purposeful Motion Only**: Use short, crisp transitions (`160–240ms`,
   `Curves.easeOutCubic`) for state feedback—checkbox checks, tab switches,
   expand/collapse sections. Avoid decorative bouncing, pulsing, or shimmer.
7. **Quiet Copy & Honest Chrome**: Write concise, direct UI copy. Remove filler
   marketing slogans, redundant helper sentences, and raw technical strings
   (such as unformatted OAuth URLs) from primary visual flow.

## Design & Polish Workflow

1. **Audit First**: Identify generic defaults in the current UI:
   - Unmodified `ColorScheme.fromSeed(...)` palettes washing surfaces.
   - Giant centered icon-in-a-rounded-box hero headers.
   - Feature bullet lists with tinted icons and obvious filler descriptions.
   - Every list item wrapped in heavy default bordered `Card`s.
   - Default `OutlineInputBorder()` boxes stacked with flat `SwitchListTile`s.
   - Redundant colored bars/pills/icons encoding the same meaning.
2. **Establish or Reuse Theme Tokens**: Centralize semantic surface, border,
   text, and accent colors in a dedicated theme file (e.g. `lib/theme/app_theme.dart`)
   with a `ThemeExtension` for custom tokens rather than scattering hex values.
3. **Structure Screens by Intent**:
   - **Onboarding / Auth**: Asymmetric or clean editorial layout, strong title,
     concise value line, real product preview (not abstract shapes), single
     high-contrast CTA.
   - **Primary List / Workspace**: Compact header with live count/status, clean
     underline or pill switcher, dense-but-breathable rows, quiet empty state,
     anchored bottom composer.
   - **Settings / Customization**: Inset grouped cards with hairline dividers,
     uppercase micro-section headers, live interactive preview framed calmly.
   - **Modals / Sheets**: Crisp drag handle, borderless-feel tonal inputs,
     segmented controls over noisy chip soup, clear primary action.
4. **Apply Micro-Polish**:
   - Tune line heights (`1.3–1.5` for body, `1.1–1.2` for headings).
   - Ensure `>= 4.5:1` contrast for readable text and `>= 44x44` touch targets.
   - Support both light and dark modes explicitly with tailored neutral palettes
     (never just auto-inverted grays).
5. **Verify Before Finishing**:
   - Run through [anti-slop-checklist.md](./references/anti-slop-checklist.md).
   - Confirm lint rules, `const` correctness, and no functional regressions.
