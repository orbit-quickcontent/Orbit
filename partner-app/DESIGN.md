# Design — ORBIT Partner App

A locked design system and behavioral-psychology architecture for the **ORBIT Partner** (Creator) mobile app, visually unified with the **ORBIT Client** app palette while tailored for Creator Dispatch workflows. Every screen reads its runtime palette and typography tokens from `lib/core/theme/`.

## Genre
`modern-minimal` · Precision Mobility & Creator Dispatch Utility (Off-White Light default matching Client App for daytime outdoor readability, with Black Dark theme toggle in Profile Settings).

## Brand & Visual Alignment (Shared with Client App)
- **Light Theme (Off-White)**: Warm Off-White canvas (`#FCF5E3`), Crisp Pure White cards and rounded bottom sheets (`#FFFFFF`), Cream muted surfaces (`#F2EAD2`), and Midnight Ink text (`#04061B`).
- **Dark Theme (Black + Midnight Ink)**: Pure Black canvas (`#000000`), Midnight Ink cards and sheets (`#04061B`), Off-White text (`#FCF5E3`).
- **Single Primary Brand Accent (`#FF7100`)**: Orbit Orange for primary CTAs (`Accept Shoot`, `Start Shoot`, `Submit`), active segmented pills, active MapLibre routes, and Midnight Ink (`#04061B`) floating navigation highlights. Text and icons placed directly on `#FF7100` always use Midnight Ink (`#04061B`); small orange labels on light surfaces use accessible burnt orange (`#C85300`).
- Zero gradient buttons, zero neon glow borders, zero harsh boxes—hierarchy relies on 16–28px radii and soft diffused `#04061B` elevation.

## Behavioral Psychology Principles Applied
1. **Cognitive Load Reduction (Hick's Law)**: Home Map workspace surfaces one Online/Offline toggle and one Goal-Gradient daily target bar above the Midnight Ink navigation dock.
2. **Spatial Predictability (`OrbitRouteTimeline`)**: Every dispatch offer, shoot schedule card, and arrival sheet displays an **Origin -> Shoot Venue** dotted vertical connector with ETAs.
3. **Goal-Gradient & Zeigarnik Effect**: Progress bars on daily targets and checkable on-set gear/shot checklists sustain momentum.
4. **Fitts's Law & Safe Decisiveness**: 54dp full-width thumb-zone Orange CTAs sit clear of quiet secondary `Decline` controls.
5. **Peak-End Rule**: Completed shoots finish with `"AWESOME!"` highlighting verified UPI payout, 5 gold stars, and quick reflection chips.

## Theme Tokens (Synced with Client App)
| Token | Off-White Light (Default) | Black Dark |
|---|---|---|
| `background` | `#FCF5E3` | `#000000` |
| `surface` | `#FFFFFF` | `#04061B` |
| `surfaceElevated` | `#F2EAD2` | `#0C102E` |
| `textPrimary` | `#04061B` | `#FCF5E3` |
| `textSecondary` | `#565563` | `#BFB8A7` |
| `primary` | `#FF7100` | `#FF7100` |
| `onPrimary` | `#04061B` | `#04061B` |
| `accentText` | `#C85300` | `#FF9238` |
| `navBar` | `#04061B` | `#04061B` |
| `ratingGold` | `#FACC15` | `#FACC15` |
| `success` | `#15803D` | `#4ADE80` |
| `danger` | `#B91C1C` | `#F87171` |
| `borderSubtle` | `#E8DFC6` | `#1EFCF5E3` |

## Typography
- Primary UI face: **Plus Jakarta Sans** (bundled locally in `assets/fonts/`).
- Numeric figures (payouts, timers, ratings, distances): tabular figures (`FontFeature.tabularFigures()`).
- Weights limited to `400`, `500`, `600`, `700`.

## Page Architecture Inventory
- `AvailableWorkScreen`: MapLibre vector workspace, floating controls, Online/Offline toggle capsule, Goal progress card, and Midnight Ink 4-tab navigation dock.
- `IncomingBookingScreen`: MapLibre route preview, payout/ETA summary, `OrbitRouteTimeline`, Orange `Accept Shoot` CTA.
- `ActiveJobScreen`: Live turn-by-turn banner, `OrbitRouteTimeline`, `"YOU ARRIVED"` checkpoint sheet, Zeigarnik checklist, and `"AWESOME!"` completion review sheet.
- `WorkHistoryScreen` (`My Shoots`): Segmented pill tabs (`UPCOMING`, `COMPLETED`, `CANCELED`), timestamped headers, payout/time summary & `OrbitRouteTimeline` cards.
- `EarningsScreen`: Interactive bar chart, `Stats`, `Breakdown`, and UPI payout sheet.
- `PartnerProfileScreen`: Identity card, Appearance switcher (`Light`, `Dark`, `System`), settings modals, and logout.
- Auth/Onboarding (`PartnerLandingScreen`, `PartnerLoginScreen`, `PartnerOtpScreen`, `PartnerOnboardingScreen`, `PermissionScreen`, `SplashScreen`).
