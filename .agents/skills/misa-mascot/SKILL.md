---
name: misa-mascot
description: Documents Misa (Misaurus), the official dinosaur mascot of hihuu-app, including character identity, 3D lighting/gradient design spec, all MisaExpression & MisaAnimation presets in MisaMascot, available raster assets in assets/app_icons/, and onboarding/UI guidelines. Use whenever adding mascot appearances, empty states, welcome screens, celebrations, alerts, onboarding slides, or app branding copy in hihuu-app.
---

# Misa (Misaurus) — hihuu Dino Mascot

## Character Identity
- **Nickname:** Misa
- **Full name:** Misaurus
- **Species:** Cute chubby green dinosaur wearing a curved red-and-white striped party hat (with a 3-strand orange tassel) and 4 glossy colorful dorsal spines (red, yellow, bubblegum pink, hot rose pink).
- **Role:** Friendly companion who accompanies users while managing tasks, habits, calendar, focus sessions, and notes in `hihuu`.
- **Tone:** Warm, encouraging, playful, concise.

## Visual & 3D Lighting Spec (Matching `assets/app_icons/`)
`MisaMascot` (`lib/widgets/misa_mascot.dart`) is built with `CustomPainter` + `AnimationController` using soft-vinyl 3D shading modeled directly after `assets/app_icons/`:
- **Anatomy:** Distinct wide, chubby rounded-dome head sitting over a plump pear-shaped body with seamless stubby legs/feet, chubby teardrop arms (pose-aware), and a curved little tail on the lower-left.
- **Key Light (Top-Left):** Warm sunlit chartreuse (`#CCF53E`) -> bright lime (`#7FD721`) -> rich mid leaf green (`#4BB414`) -> deep forest shadow (`#287A0B`).
- **Rim Light & Speculars:** Subtle cool mint rim glow (`#A2F7B2`) along the right contour, warm yellow-lime specular sheen (`#F3FFAC`) on the upper-left forehead dome, and soft specular highlights on feet and tail.
- **Ambient Occlusion:** Soft cast shadow under the chin falling onto the top of the cream belly (`#FFFFFF` -> `#C9D8BF`), cast shadow under the party hat brim, armpit shadows, and 2-layer ground contact shadow that responds to vertical hops/floats.
- **Back Spines:** 4 glossy 3D jelly domes hugging the left side of the head (Cherry Red `#FF332B`, Golden Yellow `#FFD422`, Bubblegum Pink `#FF86B6`, Hot Rose `#FF4B8E`), each with a radial gradient and crisp white specular highlight.
- **Party Hat:** Curved 3D conical hat with perspective-wrapped red/white stripes, cylindrical light-to-shadow gradient overlay, and swaying 3-strand orange tassel.

## Widget API (`lib/widgets/misa_mascot.dart`)

```dart
MisaMascot(
  size: 184,
  expression: MisaExpression.happy, // 16 expressions
  pose: MisaPose.standing,          // 8 composable body poses
  animation: MisaAnimation.auto,    // 12 motion presets (auto maps per pose + expression)
  animate: true,
  showHat: true,
  showEffects: true,                // sparkles, confetti, tears, Zzz, hearts, etc.
  onTap: () {},                     // optional interactive tap handler
)
```

## Available Poses (`MisaPose`) — Composable with Any Expression!
Every `MisaPose` can be freely combined with any `MisaExpression` and `MisaAnimation`:

| Pose | Indonesian | Visual Description | Default `auto` Motion | Great Combinations |
| --- | --- | --- | --- | --- |
| `standing` | Berdiri | Classic upright stance matching `assets/app_icons/` | Expression-driven | `standing` + `happy` / `thinking` / `cool` |
| `sitting` | Duduk | Plump seated torso with stubby feet kicked forward showing soft soles | Expression-driven | `sitting` + `sulking` / `thinking` / `sad` / `playful` |
| `meditating` | Meditasi | Floating cross-legged lotus pose with resting palms & glowing zen aura | `float` | `meditating` + `sleepy` / `daydreaming` / `proud` (Focus mode!) |
| `flying` | Terbang | Airborne tilted superhero pose with mini red cape, outstretched arms & wind streams | `float` | `flying` + `happy` / `amazed` / `cool` / `surprised` |
| `lyingBack` | Telentang | Lying flat on back, cream belly facing up, feet kicking playfully, head propped up | `breathe` | `lyingBack` + `daydreaming` / `sleepy` / `happy` / `sulking` |
| `lyingBelly` | Tengkurap / Rebahan | Cozy belly-down pose inspired by `tidur_malam.png`, paws tucked under chin | `breathe` | `lyingBelly` + `sleepy` / `daydreaming` / `winking` / `crying` |
| `peeking` | Mengintip | Cute head, hat, and chubby paws peeking up over a bottom ledge/card edge | Expression-driven | `peeking` + `winking` / `surprised` / `playful` / `loved` |
| `cheering` | Sorak | Energetic wide stance with both arms raised high | `jump` | `cheering` + `celebrating` / `amazed` / `happy` |

### Example Pose + Expression Combinations
```dart
// Focus / Zen mode
const MisaMascot(pose: MisaPose.meditating, expression: MisaExpression.daydreaming)

// Night / Chill empty state
const MisaMascot(pose: MisaPose.lyingBack, expression: MisaExpression.sleepy)

// Fast sync / onboarding boost
const MisaMascot(pose: MisaPose.flying, expression: MisaExpression.amazed)

// Playful bottom-sheet or card header peek
const MisaMascot(pose: MisaPose.peeking, expression: MisaExpression.winking)
```

## Available Expressions (`MisaExpression`)

| Expression | Indonesian | Visual Cues & Effects | Default `auto` Animation | Best Used For |
| --- | --- | --- | --- | --- |
| `happy` | Bahagia | Starry glossy dark eyes, wide open smile with pink tongue, rosy cheeks, twinkling sparkles | `idle` | Default greeting, onboarding, home welcome |
| `celebrating` | Ceria / Pesta | Happy closed `^ ^` eyes, big laugh, both arms raised cheering, floating confetti & stars | `jump` | Completing goals, streaks, wrapped summary |
| `amazed` | Kagum | Large eyes with pulsing golden 4-point stars, open awe `o` mouth, raised arms, golden sparkles | `excited` | New achievements, AI insights, milestones |
| `surprised` | Kaget | Wide white sclera eyes with small pupils, gasping mouth, arms flung out, orange shock rays | `shake` | Overdue alerts, unexpected prompts, warnings |
| `angry` | Marah | Furrowed V-brows, slanted intense eyes, red forehead flush, pulsing anger mark & steam puff | `shake` | Missed streak warning (playful), blocked action |
| `sulking` | Ngambek | Puffed rosy cheeks, side-glancing half-lidded eyes, pouting mouth, tucked arms, grumpy swirl | `droop` | Abandoned habit reminder, playful nudge |
| `daydreaming` | Melamun | Half-lidded upward gaze, soft tiny smile, floating dreamy thought cloud & bubbles | `float` | Idle screen, journaling prompt, brainstorming |
| `thinking` | Berpikir | Asymmetric brows, upward sclera glance, tiny nostrils, right hand resting on chin, pulsing dots | `sway` | Loading/searching, empty query, AI thinking |
| `sad` | Sedih | Drooping worried brows, watery tear-pooled eyes, quivering frown, drooped arms | `droop` | Empty trash/cancelled state, gentle empathy |
| `crying` | Menangis | Squeezed `> <` eyes, animated cascading tear streams & droplets, trembling sob | `tremble` | Broken long streak, destructive action confirm |
| `winking` | Kedip | Left eye winking arc, right eye glossy dark eye, cheerful wave & smile | `wave` | Tips, pro-hints, playful confirmations |
| `cool` | Keren | Dark sunglasses with diagonal shine, confident smirk, right arm thumbs-up | `idle` | Pro/settings mastery, focus session complete |
| `playful` | Melet | Starry dark eyes, cheeky smile with cute pink tongue sticking out | `excited` | Easter eggs, fun empty states, tap reactions |
| `sleepy` | Mengantuk / Tidur | Peaceful closed downward arcs, expanding translucent sleep bubble, floating `Zzz` | `breathe` | Night mode, quiet focus, late-night greeting |
| `loved` | Terharu / Suka | Pulsing pink heart eyes, intense rosy blush, `:3` smile, floating hearts | `float` | Favorites, gratitude journal, app feedback |
| `proud` | Bangga | Confident happy closed arcs, smug grin, hands on hips, golden sparkles | `idle` | Daily task completion, habit consistency |

## Available Animations (`MisaAnimation`)

| Animation | Description |
| --- | --- |
| `auto` | Automatically chooses the signature motion for the current `MisaExpression`. |
| `idle` | Gentle breathing, soft bounce, tail wag, subtle arm sway, and natural periodic blink. |
| `wave` | Friendly greeting wave with lively right-arm motion and head tilt. |
| `jump` | Energetic joyful hop with anticipation/landing squash-and-stretch physics. |
| `excited` | Rapid happy wiggle and lively tail wag. |
| `shake` | Startled or frustrated horizontal vibration. |
| `tremble` | Soft vulnerable shiver (suited for `crying` / `sad`). |
| `sway` | Slow contemplative side-to-side head tilt (suited for `thinking`). |
| `float` | Gentle dreamy vertical levitation (suited for `daydreaming` / `loved`). |
| `breathe` | Slow deep peaceful breathing cycle (suited for `sleepy`). |
| `droop` | Heavy slow sighing slump (suited for `sad` / `sulking`). |
| `none` | Static pose with no animation. |

## Reference Raster Assets (`assets/app_icons/`)
All files under `assets/app_icons/` are declared in `pubspec.yaml` and serve as the canonical visual reference for `MisaMascot`:
- `assets/app_icons/senang_biru.png` — Happy/excited greeting (basis for `MisaExpression.happy`).
- `assets/app_icons/ceria_pesta.png` — Celebrating with confetti/balloons (basis for `MisaExpression.celebrating`).
- `assets/app_icons/berpikir_krem.png` — Thinking with hand on chin (basis for `MisaExpression.thinking`).
- `assets/app_icons/kaget_meteor.png` — Surprised (basis for `MisaExpression.surprised`).
- `assets/app_icons/kedip_hitam.png` — Winking (basis for `MisaExpression.winking`).
- `assets/app_icons/keren_jempol.png` — Cool sunglasses + thumbs-up (basis for `MisaExpression.cool`).
- `assets/app_icons/melet_closeup_kuning.png` & `melet_full_kuning.png` — Playful tongue-out (basis for `MisaExpression.playful`).
- `assets/app_icons/tidur_malam.png` — Sleeping at night (basis for `MisaExpression.sleepy`).

## Usage Guidelines
- **Prefer `MisaMascot` over static PNGs:** Use the animated `MisaMascot` widget so Misa renders crisply at any size and reacts dynamically with expressions & motion.
- **Onboarding:** Introduce **Misa / Misaurus** on the very first slide of `lib/screens/onboarding_screen.dart` with interactive tap-to-cycle expressions (`MisaMascot(size: 204, expression: ..., onTap: ...)`).
- Keep mascot copy localized (Indonesian & English) and friendly without cluttering the UI.
