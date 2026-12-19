# Anti-Slop UI Checklist

Use this checklist before completing any UI design or polish task.

## Visual Restraint (Eliminate AI Slop Tells)
- [ ] No default purple/indigo/blue-to-pink gradients used as decoration.
- [ ] No giant centered icon inside a pastel rounded square as the hero graphic.
- [ ] No generic 3-row "feature bullet" marketing checklist on app sign-in.
- [ ] No glassmorphism blur spam, glowing neon borders, or excessive shadows.
- [ ] No triple-encoding of the same status (e.g., side bar + colored checkbox + bright badge).
- [ ] No unstyled default `OutlineInputBorder` stacked across forms and toolbars.
- [ ] No filler marketing copy, buzzwords, or exclamation-heavy empty states.
- [ ] No sparkle (`✨`) icons used to decorate ordinary buttons or headings.

## Color & Theme Discipline
- [ ] Dedicated neutral surface palette for **both** light and dark modes.
- [ ] Elevated cards are separated by subtle luminance + hairline border, not heavy elevation.
- [ ] Accent color is used sparingly for active states, primary CTAs, and completion feedback.
- [ ] Tinted chips/badges use restrained opacity (`0.08–0.14`) and readable foreground contrast.
- [ ] Text uses a maximum of 3 clear hierarchy tones (primary, secondary, muted).
- [ ] Destructive/error colors are muted and purposeful, not harsh neon red everywhere.

## Typography & Data Clarity
- [ ] Display/screen titles use tight letter spacing (`-0.3` to `-0.8`).
- [ ] Grouped section labels use crisp uppercase tracked micro-type (`11px`, `w600–w700`).
- [ ] Numbers (counts, times, percentages) use `FontFeature.tabularFigures()`.
- [ ] Proper text truncation (`maxLines` + `TextOverflow.ellipsis`) prevents overflow.

## Layout & Spacing Rhythm
- [ ] Consistent `4pt` / `8pt` spacing grid across padding, gaps, and margins.
- [ ] Harmonious nested border radii (`innerRadius < outerRadius`).
- [ ] Settings are grouped into inset cards with hairline internal dividers.
- [ ] Primary actions are reachable and unmistakably clear without competing CTAs.
- [ ] Touch targets for interactive icons and checkboxes are comfortably tappable.

## Interaction & Craft
- [ ] Subtle, fast transitions (`160–240ms`, `Curves.easeOutCubic`) on interactive changes.
- [ ] Stateful controls give immediate visual confirmation (pressed, selected, completed).
- [ ] Empty states are quiet, helpful, and actionable.
- [ ] Live previews look like authentic product artifacts, not gradient template mockups.
