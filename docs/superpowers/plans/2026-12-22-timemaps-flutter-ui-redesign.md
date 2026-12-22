# TimeMaps / IML Ops Flutter App — Swiss Minimalist UI/UX Redesign Plan

> **For agentic workers:** Execute this plan task-by-task using checkbox (`- [ ]`) tracking. All product source files are untouched during planning. Commit after each task passes `flutter analyze` and its tests.

**Goal:** Transform `timemaps_app` into a calm, fast, Swiss warm-stone minimalist operations app matching `server/public/index.html`, with zero layout/contrast/overflow/RTL defects, first-class Light & Dark modes, above-the-fold operational clarity, and rock-solid error/loading/validation states across all 16 screens and 17 shared widgets.

**Architecture:** Replace the incumbent Indigo/Slate + heavy `LiquidGlass` styling with a unified **Swiss Warm-Stone Design System** (`AppTokens` `ThemeExtension` + Material 3 `ColorScheme` light/dark) powered by bundled `IBM Plex Sans` and `JetBrains Mono` fonts. Flatten nested card soup into hairline-bordered rows (`1px` `#E4E4DF` light / `#2D2D28` dark), replace `LiquidGlassNavBar` with a crisp hairline `NavigationBar` (and adaptive `NavigationRail` at `≥ 600dp`), collapse redundant chrome on `OpsDashboardScreen` so live store deployments appear above the fold on `360×800`, and systematically harden every screen's validation, error handling, confirmation dialogs, touch targets (`≥ 48×48dp`), text scaling (`1.0–1.5`), and RTL directionality.

**Tech Stack:** Flutter (Dart `>=3.2.0 <4.0.0`), Material 3, `intl: ^0.19.0`, `http: ^1.2.1`, `url_launcher: ^6.3.0`, `image_picker: ^1.1.2`, bundled `IBM Plex Sans` & `JetBrains Mono` TTF fonts (no new package dependencies required).

**Audit Baseline:** Commit `f8ee18a` (`2026-11-03`). `flutter analyze` reports `No issues found! (ran in 45.5s)`.

---

## Global Constraints

- **Scope:** `timemaps_app/` only. Do NOT modify `server/public/index.html` or backend schemas.
- **Visual Direction:** Unified Swiss warm-stone minimalism matching `server/public/index.html` (`IBM Plex Sans` + `JetBrains Mono`, warm stone neutrals, `1px` hairline borders, single accent `#1E40AF` light / `#93C5FD` dark, zero gradients, zero drop shadows on cards, zero `BackdropFilter` blur).
- **Theme Mode:** First-class Light AND Dark Material 3 themes respecting `ThemeMode.system` with an optional user override in `OperatorProfileSheet` (persisted via an in-memory `ValueNotifier<ThemeMode>` until a storage dependency is explicitly approved).
- **Typography Floor:** Minimum font size **`11sp`** across the entire app (no `9.0`, `9.5`, `10.0`, or `10.5` micro text). Tabular numerals (`FontFeature.tabularFigures()`) on all dates, times, pass numbers, counts, and customer codes.
- **Touch Targets:** Minimum **`48×48dp`** hit target for every interactive control on Android (satisfies iOS `44×44pt` too), with at least `8dp` separation between adjacent controls.
- **WCAG Contrast:** Every text/background pair MUST meet **WCAG AA ≥ 4.5:1** (all exact pairs verified below).
- **Zero Emojis / Clichés:** Remove all emoji characters (`🚀`, `⭐`, `🏪`, `👤`, `🪪`) and exclamation-heavy marketing copy from UI chrome, snackbars, badges, and buttons. Replace star emojis with `Icons.star_rounded`.
- **Login Demo Gating (User Scope Decision A3 Resolution):**
  - Default release builds (`ENABLE_DEMO_PERSONAS` unset / `false` in `kReleaseMode`): **zero** pre-filled email/password, **zero** hardcoded passwords, and **zero** One-Tap Demo Personas visible on `LoginScreen`.
  - Debug / explicit demo builds (`!kReleaseMode` or `--dart-define=ENABLE_DEMO_PERSONAS=true`): demo persona selection is tucked inside a **collapsed** `"Demo access"` bottom sheet / secondary link — never stacked cards dominating the login screen.
  - *Assumption to confirm before Task 8:* verify whether internal QA APKs pass `--dart-define=ENABLE_DEMO_PERSONAS=true` or rely on `kDebugMode`.
- **RTL Readiness:** All 39 hardcoded directional LTR calls migrate to `EdgeInsetsDirectional`, `AlignmentDirectional`, `PositionedDirectional`, and `Icons.arrow_back` / mirrored directional chevrons; add RTL smoke tests wrapped in `Directionality(textDirection: TextDirection.rtl)`.
- **No Unnecessary Dependencies:** Do NOT add `google_fonts`, `shared_preferences`, or other pub packages without explicit approval; bundle font TTF files under `timemaps_app/assets/fonts/` so the app renders crisply offline in UAE hypermarket basements.
- **No Screenshot Misattribution:** Root PNGs (`screen_ops_live.png`, `screen_timemap_grid.png`, etc.) are dated **`01-11-2026`**, predating commits `8006f0e` through `f8ee18a` (`2026-11-02`/`2026-11-03`). Every finding below cites the **current source code** at `f8ee18a`.

---

## 1. Current-State UX & Visual Audit (`f8ee18a`)

### 1.1 Anti-Pattern Verdict: **Significant Issues**
- **Deceptive / risky defaults (High):** `promoter_audit_page.dart:38-44` pre-fills ratings as `5/5/4/5` and glowing feedback text (`"Active shopper engagement, pristine uniform and stand hygiene."`), encouraging rubber-stamped audits.
- **Silent data loss / dropped inputs (High):** `create_drop_page.dart:33,37,126-132` displays `_priority` pills and `_accessNotesController`, yet `ApiService.createDrop` never sends them (`logistics_drops.delivery_notes` already exists at `schema_neon.sql:82`). Same in `create_collection_page.dart:33,37,126-132` where `_destinationDepot` and `_teardownNotesController` are silently discarded (`logistics_collections.collection_notes` exists at `schema_neon.sql:96`).
- **Hardcoded demo credentials (High):** `login_screen.dart:17-18,244-299` ships pre-filled `ops@imlme.com` / `admin123` and four giant persona cards in production UI.
- **Fake / misleading data (Medium):** `login_screen.dart:152` hardcodes `'74+ Retail Stores Synchronized'`; `promoter_home_screen.dart:242` always greets `'Good Morning, Ready for Work?'` regardless of time of day; `promoter_home_screen.dart:58-63` falls back to showing someone else's store/shift if no match is found without telling the user; `timemap_calendar_screen.dart:515` shows filtered matrix counts on the "Master Operations Roster" Excel export tab.

### 1.2 Heuristic Verdicts (Nielsen H1–H10)

| Heuristic | Verdict | Deciding Finding(s) |
|---|---|---|
| **H1: Visibility of system status** | **Broken (P1)** | `supervisor_hub_screen.dart:128-152` and `badge_tracker_screen.dart:66-90` show no loading state while updating drop/collection/badge status and swallow failures silently. `ops_dashboard_screen.dart:114-138` shows "No active stores" on network errors instead of an error state with Retry. `badge_tracker_screen.dart:96-98` computes KPI counts from the *filtered* `_badges` list so tapping "HR Review" turns Security & Approved to `0`. |
| **H2: Match real world** | **Strained (P2)** | `app_theme.dart:4` carries a leftover `"MyWisdom Healthcare Aesthetic"` comment. `operator_profile_sheet.dart:65` displays raw enum `OPS_ADMIN`. `create_drop_page.dart:359` shows raw `u.role` enums. `timemap_calendar_screen.dart:445` uses cryptic `"1 Cmp"` abbreviation. |
| **H3: User control & freedom** | **Broken (P1)** | `supervisor_hub_screen.dart:128-152` marks drops Delivered / collections Collected with zero confirmation or undo. `supervisor_hub_screen.dart:169` & `promoter_home_screen.dart:199` navigate to `LoginScreen` without clearing `ApiService.currentUser = null` or confirming sign-out. |
| **H4: Consistency & standards** | **Broken (P1)** | Mobile app (Indigo `#1E1B4B`, Cobalt `#2563EB`, Slate `#F8FAFC`, `LiquidGlass` blur, default Roboto, glowing dots, dual shadows) contradicts the web console (`server/public/index.html`: Swiss warm-stone `#F9F9F8`, `#1A1A17`, `IBM Plex Sans` + `JetBrains Mono`, flat `1px` borders). Actions duplicate across `OpsDashboardScreen`'s horizontal button carousel and `OperationsMenuPage`'s hidden `grid_view_rounded` header icon. |
| **H5: Error prevention** | **Broken (P1)** | `create_project_page.dart:195-205` allows `endDate < startDate`. `promoter_audit_page.dart:38-44`, `create_drop_page.dart:34-36`, `create_collection_page.dart:34-36` pre-fill submission values instead of empty fields/hints. All creation forms validate only on submit via transient SnackBar instead of inline field `errorText`. `store_management_screen.dart:64-69` sorts `'All'` alphabetically *inside* the chains list. |
| **H6: Recognition over recall** | **Strained (P2)** | `ops_dashboard_screen.dart:252` hides the entire `OperationsMenuPage` behind an unlabeled `grid_view_rounded` icon. `timemap_calendar_screen.dart:418-489` scrolls the store name column off-screen horizontally in `DataTable`, leaving anonymous `"1 Shift"` pills. |
| **H7: Flexibility & efficiency** | **Strained (P2)** | `badge_tracker_screen.dart:190` fires an HTTP request on **every keystroke** with no debounce, flashing a full skeleton list each character. No quick "Today" jump button in `OpsDashboardScreen` after scrolling multi-week calendar days. |
| **H8: Aesthetic & minimalist design** | **Broken (P1)** | `ops_dashboard_screen.dart:243-527` stacks ~700px of chrome (AppBar + Date Card + 66px Calendar Strip + 2×2 KPI cards + 36px Action Carousel + Search/Emirate Card + SectionHeader) **before the first store card** — pushing primary content below the fold on `360×800`. Date appears **3 times** (subtitle, Date Switcher card, Calendar Strip). `store.emirate` appears **twice** on every store card (`ops_dashboard_screen.dart:752,759`, `supervisor_hub_screen.dart:524,532`, `timemap_calendar_screen.dart:272,282`). Triple-nested boxing (`AppCard` → `AppCard.flat` → `AppCard`) with dual ambient shadows (`blurRadius: 24`). |
| **H9: Recognize, diagnose, recover from errors** | **Broken (P1)** | All API catch blocks return empty lists/`false`/`null` without surfacing actionable messages or retry buttons. `create_*` pages use generic `"Please try again"` snackbars. `startTime.substring(0, 5)` lacks length guards in `timemap_calendar_screen.dart:345`, `supervisor_hub_screen.dart:606`, `promoter_home_screen.dart:302` (crash risk on empty/short strings). |
| **H10: Help & documentation** | **Holds (P3)** | Concise contextual empty states and field hints exist, though bloated guidance banners at the top of `create_badge_page.dart`, `create_drop_page.dart`, and `create_schedule_page.dart` waste vertical space and should become 1-line subtitles. |

### 1.3 Accessibility, Contrast, Typography & Performance Findings

| Category | Verified Issue (Exact `file:line`) | Impact |
|---|---|---|
| **Contrast (WCAG FAIL)** | `app_theme.dart:17` `AppColors.textMuted` (`#94A3B8`) on `#FFFFFF` = **2.56:1** (on `#F8FAFC` = **2.44:1**). Used for ALL captions, form labels, hints, subtitles, weekday headers, and inactive bottom nav items (`liquid_glass.dart:329,336,375,382`). | Nearly illegible in bright UAE retail lighting / outdoors. |
| **Micro Typography** | `app_theme.dart:63` (`10.5`), `kpi_tile.dart:85,106,147` (`9.5`, `9.0`), `ops_dashboard_screen.dart:612,638` (`9.5`, `9.0`), `timemap_calendar_screen.dart:448` (`9.0`), `filter_pill.dart:66` (`9.5`), `status_badge.dart:28` (`10.0`). | Below Android/iOS readability floor (`11sp`/`11pt`). |
| **Shrinking / Clipping Text** | `FittedBox` wraps titles/buttons/labels in `app_screen_scaffold.dart:72,83`, `app_button.dart:137`, `kpi_tile.dart:65,78,155,164`, `ops_dashboard_screen.dart:322,331,875`, `supervisor_hub_screen.dart:294`. `status_badge.dart:123` locks `height: 24`. `liquid_glass.dart:342,388` sets `overflow: TextOverflow.visible`. | Unpredictable micro-text at narrow widths and vertical clipping/collisions at `textScaler: 1.3+`. |
| **Touch Targets (< 48dp)** | `ops_dashboard_screen.dart:277,357` (`36×36`), `ops_dashboard_screen.dart:383` (`36`), `supervisor_hub_screen.dart:554,562` (zero min constraints), `store_management_screen.dart:385` (zero min constraints), `badge_tracker_screen.dart:430` (~26dp chip), `filter_pill.dart:25` (`32`), `operator_profile_sheet.dart:158` (`32`), `promoter_home_screen.dart:279` (`Size.zero`), `searchable_select_field.dart:102` (`36`). | High mis-tap rate on phones in the field. |
| **Dark Mode** | `main.dart:18` defines `theme: AppTheme.lightTheme` only; zero `darkTheme` or `themeMode`. | Blinding white screens during night teardowns / dim warehouse shifts. |
| **RTL (39 LTR hits)** | 39 occurrences across 16 files (`ops_dashboard_screen.dart`: 5, `app_screen_scaffold.dart`: 4, `create_schedule_page.dart`: 4, `kpi_tile.dart`: 4, `liquid_glass.dart`: 2, `app_text_field.dart`: 2, all create/audit pages: 2 each, `sticky_action_bar.dart`: 1, `operator_profile_sheet.dart`: 1). | Broken layout mirroring when switching to Arabic locale. |
| **GPU / Scroll Perf** | `liquid_glass.dart:119-120` runs `BackdropFilter(ImageFilter.blur(sigmaX: 22, sigmaY: 22))` continuously over scrolling content; `ops_dashboard_screen.dart:548`, `store_management_screen.dart:236`, `badge_tracker_screen.dart:247`, `supervisor_hub_screen.dart:335` use `ListView.separated(shrinkWrap: true)` inside `CustomScrollView`, defeating lazy viewport recycling for 73+ stores! | Frame drops and high memory churn on budget Android devices. |
| **Emojis & Hardcoded Styles** | 54+ inline style/emoji/FittedBox hits across 14 screens (top offenders: `ops_dashboard_screen.dart`: 10, `promoter_audit_page.dart`: 7, `create_badge_page.dart`: 6, `create_project/promoter/store`: 5 each). | Visual inconsistency and unprofessional tone. |

---

## 2. Target Design System: Swiss Warm-Stone Minimalism

Matches `server/public/index.html` directly so web and mobile feel like **one cohesive flagship product**.

### 2.1 Verified Color Tokens & WCAG AA Contrast Matrix

| Semantic Token | Light Value | Dark Value | Verified Contrast (on paired bg) |
|---|---|---|---|
| `canvas` | `#F9F9F8` (`stone-50`) | `#11110F` | — |
| `surface` | `#FFFFFF` | `#1A1A17` | — |
| `surfaceSubtle` | `#F3F3F1` (`stone-100`) | `#242420` | — |
| `surfaceHover` / pressed | `#EDEDE9` (`stone-150`) | `#2D2D28` | — |
| `borderSubtle` | `#E4E4DF` (`stone-200`) | `#2D2D28` | Hairline divider only (`1.0dp`) |
| `borderStrong` | `#D1D1C8` (`stone-300`) | `#45453E` | Focused/outlined input border |
| `textPrimary` | `#1A1A17` (`stone-900`) | `#F4F4F0` | **16.56:1** light / **17.14:1** dark on `canvas` |
| `textSecondary` | `#525248` (`stone-600`) | `#C4C4BA` | **7.50:1** light on `canvas` / **9.93:1** dark on `surface` |
| `textMuted` | `#68685E` | `#9B9B90` | **5.07:1** on `#F3F3F1` / **5.55:1** dark on `#242420` *(fixes 2.56:1 FAIL)* |
| `inkPrimary` (Primary CTA) | `#1A1A17` (fg `#FFFFFF`) | `#F4F4F0` (fg `#11110F`) | **17.44:1** light / **17.14:1** dark |
| `accent` (Single Accent — Swiss Blue) | `#1E40AF` (fg `#FFFFFF`) | `#93C5FD` (fg `#0F172A`) | **8.72:1** light on white / **9.67:1** dark on surface |
| `accentSoft` | `#EFF6FF` (fg `#1E40AF`) | `#172554` (fg `#93C5FD`) | **8.01:1** light / **8.15:1** dark |
| `success` / `successSoft` | `#047857` / `#ECFDF5` | `#6EE7B7` / `#06281E` | **5.21:1** light / **10.36:1** dark |
| `warning` / `warningSoft` | `#B45309` / `#FFFBEB` | `#FCD34D` / `#2E1F05` | **4.84:1** light / **11.08:1** dark |
| `danger` / `dangerSoft` | `#B91C1C` / `#FEF2F2` | `#FCA5A5` / `#331111` | **5.91:1** light / **9.00:1** dark |

> **Color restraint rule:** Remove the 6 rainbow `retailerColors()` hues and `AppColors.purple`. Retailer avatars use neutral monochrome stone initials (`surfaceSubtle` fill, `textSecondary` text, `1px borderSubtle`). Color is reserved strictly for: (1) primary selection / active links (`accent`), (2) semantic status indicators (`success` / `warning` / `danger`), and (3) monochrome ink hierarchy.

### 2.2 Typography Scale (`IBM Plex Sans` + `JetBrains Mono`, `11sp` floor)

| Role (`AppText`) | Material 3 Role | Family | Size | Weight | Height | Letter-Spacing | Notes |
|---|---|---|---|---|---|---|---|
| `display` | `headlineSmall` | IBM Plex Sans | `22sp` | `w700` | `1.20` | `-0.4` | Screen heroes, KPI figures (with `tabularFigures`) |
| `titleLarge` | `titleLarge` | IBM Plex Sans | `18sp` | `w600` | `1.25` | `-0.2` | Top bar title, sheet headers |
| `title` | `titleMedium` | IBM Plex Sans | `15sp` | `w600` | `1.30` | `-0.1` | Card/store titles, section titles |
| `bodyBold` | `bodyLarge` | IBM Plex Sans | `14sp` | `w600` | `1.40` | `0.0` | Primary row labels, buttons |
| `body` | `bodyMedium` | IBM Plex Sans | `14sp` | `w400` | `1.45` | `0.0` | Standard prose, inputs |
| `bodySmall` | `bodySmall` | IBM Plex Sans | `13sp` | `w400` | `1.40` | `0.0` | Metadata rows, subtitles |
| `label` | `labelLarge` | IBM Plex Sans | `12sp` | `w600` | `1.25` | `0.1` | Tabs, filter chips, field labels (Sentence case, never micro uppercase) |
| `caption` | `labelMedium` | IBM Plex Sans | `11.5sp` | `w500` | `1.30` | `0.1` | Secondary timestamps, helper text |
| `overline` | `labelSmall` | IBM Plex Sans | `11sp` | `w600` | `1.20` | `0.6` | Sparingly used table column headers (`11sp` hard floor) |
| `mono` | — | JetBrains Mono | `12sp` | `w500` | `1.30` | `-0.1` | Shift times (`14:00 – 22:00`), pass `#`, customer codes, tabular figures |

### 2.3 Spacing, Radius, Elevation & Motion
- **Spacing grid (4dp base):** `xs=4`, `sm=8`, `md=12`, `lg=16`, `xl=24`, `xxl=32`. Horizontal screen gutter: `16dp` (phone), `24dp` (`≥ 600dp` tablet).
- **Radius scale:** `xs=4` (tags/status chips/table cells), `sm=6` (buttons/inputs/keycaps), `md=10` (cards/banners/nav indicator), `lg=16` (bottom sheets & dialogs top corners). **No `999` pills for cards or primary CTAs**; keep `borderRadius: 6` or `8` for crisp Swiss geometry.
- **Elevation:** **Flat by default.** Cards use `color: tokens.surface`, `elevation: 0`, `Border.all(color: tokens.borderSubtle, width: 1)`. Bottom sheets and menus use a single `1px` top/outer border + soft tonal scrim. Zero dual `24px` ambient drop shadows.
- **Motion:** `180ms` `Curves.easeOutCubic` for tab/filter/expand transitions; `0ms` when `MediaQuery.disableAnimationsOf(context)` is `true` (Reduce Motion helper `appMotionDuration(context, ms)`).

### 2.4 Platform Adaptation & Navigation Architecture
- **Phone (`< 600dp`):** Docked flat bottom `NavigationBar` (`surface` background, `1px` top `borderSubtle`, height `64dp` + bottom safe-area inset, **4 destinations:** `Live`, `Schedule`, `Badges`, `Stores`). Single crisp `Icons.add` primary action button (`FloatingActionButton` or header action opening the clean `QuickCreateSheet` with all 6 actions + link to `OperationsMenuPage`).
- **Tablet / Expanded (`≥ 600dp`):** Same 4 destinations in a docked `NavigationRail` on the start edge (respects RTL!) with content constrained to `maxWidth: 1040dp` centered.
- **System Back & Edge-Swipe:** Use standard `MaterialPageRoute` (or `PageTransitionsTheme` with `CupertinoPageTransitionsBuilder` on iOS and `ZoomPageTransitionsBuilder` / `FadeForwardsPageTransitionsBuilder` on Android) so iOS edge-swipe back and Android predictive Back always work natively.

---

## 3. Above-the-Fold Redesign Blueprint: `OpsDashboardScreen`

Current phone viewport (`360×800`) spends **~700px on chrome** before the first store card. Target layout drops chrome to **~248px**, so **1.5–2 full Live Store cards appear immediately on launch**:

```text
+------------------------------------------+  0dp
| Live Ops                          [?] [M]|  56dp  Title + Search icon + Avatar (48dp targets)
| Wed, 22 Dec · Today           [Today] [+]|  (Search expands inline only when tapped)
+------------------------------------------+  56dp
|  Mon   Tue  [Wed]  Thu   Fri   Sat   Sun |  60dp  Slim 1-row date strip (number + subtle count dot)
|  20    21    22    23    24    25    26  |        Tap month header / calendar icon for DatePicker
+------------------------------------------+ 116dp
| 12       | 28       | 3        | 1       |  56dp  Single hairline KPI strip (tabular-nums)
| Stores   | Staff    | Drops    | Collect |        Tap Drops/Collect to jump, Stores/Staff info
+------------------------------------------+ 172dp
| [All] [Dubai] [Abu Dhabi] [Sharjah] ...  |  48dp  Compact emirate filter chips (36dp vis / 48dp hit)
+------------------------------------------+ 220dp
| Lulu Hypermarket - Al Barsha             |  <-- FIRST STORE CARD VISIBLE ABOVE THE FOLD!
| Lulu · Dubai · Lead: Babar Abdul Majeed  |
| ---------------------------------------- |
| OGX Roadshow 2026                1 staff |
|   Sony                  14:00–22:00  [●] |  (Tap row to reveal Call / WhatsApp / Audit sheet)
|   Break 17:00–17:45                      |  (OR sleek 3-icon row aligned right, 48dp touch!)
| ---------------------------------------- |
| Sadia Sampling Plan              1 staff |
|   Abdul Jabbar          17:00–22:00  [●] |
+------------------------------------------+
| +--------------------------------------+ |  64dp  Flat docked hairline NavigationBar
| |  Live   | Schedule | Badges | Stores | |        (48dp+ hit area per item, 11.5sp labels)
| +--------------------------------------+ |
+------------------------------------------+ 800dp
```

**What this removes:**
- Duplicate date subtitle AND giant Date Switcher card (date shown once cleanly + chevron/picker trigger).
- Redundant Refresh icon button (pull-to-refresh remains, plus subtle "Updated HH:mm" / retry on error).
- Cluttered 36px horizontal Quick Action carousel (moved to single `+` FAB → `QuickCreateSheet`).
- Triple-nested card-in-card-in-card boxes (replaced by flat `1px` hairline dividers inside one clean store card).
- Duplicate `emirate` badge right beside `retailer • emirate`.
- Giant inline `Call` / `WhatsApp` / `Audit` button triples under every promoter (replaced by sleek icon actions `48×48dp` or row tap action sheet — keeping cards compact, calm, and scannable).

---

## 4. Screen-by-Screen Redesign Summary (All 16 Screens)

1. **`login_screen.dart`:** Clean centered editorial form (`maxWidth: 400`). Logo + `"IML Ops"` + `"Field Operations"` subtitle (no fake `"74+ Retail Stores"` badge). Empty email/password fields with inline validation & autofill hints (`AutofillHints.email`, `AutofillHints.password`). `ENABLE_DEMO_PERSONAS` dart-define (default `false` in release, `true` in debug): when enabled, one subtle text button `"Use demo account"` opens a clean modal bottom sheet with the 4 personas (never filling the screen).
2. **`ops_dashboard_screen.dart`:** Above-the-fold blueprint above. Lazy `SliverList.separated` (fixes `shrinkWrap: true` perf bug!). Inline expandable search bar with 250ms debounce. Dedicated error banner with `Retry` when Supabase fails. Smart `"Jump to Today"` pill when viewing a non-today date. Store cards use hairline dividers between campaigns & promoter rows (zero nested boxes).
3. **`timemap_calendar_screen.dart`:** 3 clean hairline underline tabs (`Timeline`, `Matrix`, `Export` — replaces bulky segmented card). Timeline uses lazy `SliverList` and safe time formatter (`formatShiftRange`). Matrix replaces raw `DataTable` with a **pinned-left-column synchronized horizontal scroll grid** so store names never scroll out of view; cells show compact monospace shift counts (`1`, `2`, `—`) tinted in `accentSoft`. Export tab clarifies it exports the *full master roster* (never filtered matrix counts) and shows last sync timestamp + real error toast on launch failure.
4. **`badge_tracker_screen.dart`:** **Fixes global KPI bug** by fetching/caching unfiltered counts separately from filtered display list (`_allBadges` filtered locally with debounced search — zero per-keystroke HTTP flicker!). Compact 1-row hairline stage strip (`HR | Security | Ready | Approved`). 3-step hairline progress bar (`11sp` labels). Explicit `48dp` `"Update stage"` button opening a clean bottom sheet with radio stages + inline optional `badgeNumber`/`notes` fields (persisted via existing `ApiService.updateBadgeStatus` params!) + loading spinner & error snackbar with Retry.
5. **`store_management_screen.dart`:** Fixes `'All'` sorting bug (always pinned first). Moves search/chain/emirate into a compact non-boxed toolbar row with `"Reset"` chip only when filtered. Converts list to lazy `SliverList.separated`. Clean 2-line store card: store name + mono `#code` tag; `Chain · Emirate · City`; compact divider; `Field lead` / `SMN` in clean 2-col metadata grid; `Call` (`48dp`) + `Edit` (`48dp`).
6. **`supervisor_hub_screen.dart`:** Clean profile header card (avatar + name + single status dot, hairline 3-col stat row). Underline `TabBar` (`Inspections`, `Logistics`). Drops/Collections actions require a **confirmation dialog** (or optimistic update + **Undo** snackbar), show per-card loading indicator while awaiting API, and display real error message if API returns `false`. Photo capture honestly says `"Captured locally — upload pending"` until backend upload wiring exists (no false `"verified & uploaded"` lie!). Sign out prompts confirmation AND clears `ApiService.currentUser = null`.
7. **`promoter_home_screen.dart`:** Time-aware greeting (`Good morning` / `afternoon` / `evening`). Honest empty/fallback state when no shift matches the logged-in promoter (never silently displays someone else's shift!). Clean hairline shift card with mono times, checklist rows with `48dp` tap height, supervisor contact card with `48×48dp` Call & WhatsApp buttons, sticky bottom primary CTA (with clock-out confirmation dialog instead of accidental tap), zero emojis, clears `ApiService.currentUser = null` on sign-out.
8. **`operations_menu_page.dart`:** Replaces bloated `IconBox` + `StatusBadge` + title + subtitle cards with a crisp Swiss **grouped hairline list** (like Settings / Linear mobile): 3 clean groups (`Logistics`, `Scheduling & Access`, `Master Data`), `1px` dividers, clean monochrome icon + title + 1-line subtitle + directional chevron. Remove duplicate `"Operator Login / Switch Role"` row (belongs cleanly in `OperatorProfileSheet`).
9. **`create_schedule_page.dart`:** Split into clean modular sections (`lib/widgets/batch_calendar_grid.dart` + screen). Remove bloated top guidance banner (use subtitle). Compact form card with hairline dividers. Monospace calendar grid with `44–48dp` tap cells, clear today ring, selected solid `inkPrimary`, `Peak (Thu–Sun)` / `All` / `Clear` crisp text/outlined actions. Inline validation error text before submit. Guarded `StickyActionBar` displaying live shift + hour total.
10. **`create_drop_page.dart`:** Remove pre-filled `_manifestController` text (use `hint` + tap-to-toggle quick-add chips that clearly show selected/added state). Persist `_priority` and `_accessNotesController` into `delivery_notes` via `ApiService.createDrop(..., deliveryNotes: ...)` so user input is NEVER silently lost! Remove bloated top banner. Inline validation.
11. **`create_collection_page.dart`:** Remove pre-filled `_itemsController` text (use `hint` + toggleable quick-add chips). Persist `_destinationDepot` and `_teardownNotesController` into `collection_notes` via `ApiService.createCollection(..., collectionNotes: ...)`. Remove bloated top banner. Inline validation.
12. **`create_badge_page.dart`:** Remove bloated top banner. Clean 3-section hairline form with inline required-field errors, `ApiService.currentUser?.name` defaulting `submittedBy` instead of hardcoded `'Operations Lead'`, and zero emojis on success snackbar.
13. **`create_store_page.dart`:** Keep responsive `< 340dp` stacking. Add inline required validation (`storeName`), phone format hint/validation, clean hairline grouping, and remove emoji on success snackbar. Fix dynamic chain loading so `storeToEdit` chain is never overwritten.
14. **`create_project_page.dart`:** Add `endDate >= startDate` validation (inline error + clamp/auto-adjust `endDate` when `startDate` moves past it). Inline required validation on `name` and `client`. Remove emoji on success snackbar.
15. **`create_promoter_page.dart`:** Inline required validation on `name` and `phone` (and optional email regex validation when non-empty). Replace `FilterPill` gender toggle with crisp Material 3 `SegmentedButton<String>`. Remove emoji on success snackbar.
16. **`promoter_audit_page.dart`:** **Remove rubber-stamped `5/5/4/5` and pre-filled praise text!** Initialize scores to `0` (unrated) and require rating all 4 dimensions before submitting (submit bar dynamically shows `"Rate all 4 criteria (2/4)"`). Clean star rating buttons with `48dp` height, `Icons.star_rounded` (no emoji), and optional blank coaching notes with helpful placeholder. Show live average only once ≥ 1 criterion is scored.

### 4.1 Widget Fate Matrix (All 17 Widgets)

| File | Action | Purpose in Redesigned System |
|---|---|---|
| `app_theme.dart` | **Rewrite** | `AppTokens` `ThemeExtension` (light + dark), `AppColors` aliases for clean migration, `AppText` (`IBM Plex Sans` + `JetBrains Mono`, `11sp` floor), `AppSpacing`, `AppRadius`, `ThemeData` light & dark, `themeModeNotifier`. |
| `liquid_glass.dart` | **Deprecate & remove usages** | Replace `LiquidGlassNavBar` in `ops_dashboard_screen.dart` with `AppBottomNav` (flat hairline `NavigationBar` + tablet `NavigationRail`). Keep file deleted or unused stub only after all imports removed. |
| `app_bottom_nav.dart` | **Create** | Responsive Swiss hairline `NavigationBar` (`< 600dp`) and `NavigationRail` (`≥ 600dp`) with 4 destinations, `≥ 48dp` targets, RTL-safe. |
| `app_card.dart` | **Refine** | Hairline `1px` flat card (`AppShadows` removed), `AppCard.grouped` for hairline-divided list sections, crisp `IconBox` (`surfaceSubtle` neutral default). |
| `app_button.dart` | **Refine** | Minimum `44–48dp` tap height (via `MaterialTapTargetSize.padded` even on compact buttons), remove `FittedBox` text shrinking, crisp `6dp` radius, zero shadows, `inkPrimary` primary / hairline `secondary` / `dangerSoft` destructive / `accent` text. |
| `app_screen_scaffold.dart` | **Refine** | Remove `FittedBox` on AppBar title/subtitle (allow clean ellipsis / `18sp` inline title), use `SliverMainAxisGroup` / accept lazy `slivers` cleanly, optional `floatingActionButton`, RTL-safe `EdgeInsetsDirectional`. |
| `app_text_field.dart` | **Refine** | Sentence-case `label` (`12sp` `textSecondary`, AA contrast), crisp `6dp` radius, `borderSubtle` default / `accent` focus (`1.5dp`), clean `errorText`, RTL-safe `EdgeInsetsDirectional`. |
| `app_date_field.dart` | **Refine** | Sentence-case label, `48dp` height, mono tabular date formatting, `errorText` support, theme-aware picker colors (light + dark). |
| `kpi_tile.dart` | **Refine** | Add `KpiStrip` (single compact hairline horizontal 4-cell strip for Dashboard & Badge Tracker with `tabularFigures` and `11.5sp` labels). Keep `KpiTile` updated with `11sp+` text and zero `FittedBox`. |
| `status_badge.dart` | **Refine** | Remove glowing dot `boxShadow`, remove fixed `height: 24` (use `minHeight: 22` + padding so `1.3–1.5` text scale never clips!), sentence-case `11sp` labels, crisp `4dp` tag radius, theme-aware semantic colors. |
| `filter_pill.dart` | **Refine** | Crisp `6dp` radius chip (or `8dp`), wrapped in `ConstrainedBox(minHeight: 48)` hit zone (visual height `34dp`), `12sp` text, AA contrast in light & dark modes. |
| `initials_avatar.dart` | **Refine** | Monochrome stone fill (`surfaceSubtle`) + `1px borderSubtle` + `textSecondary` initials (drops rainbow retailer colors). |
| `section_header.dart` | **Refine** | Drop mandatory `IconBox` + uppercase `microLabel` stack; render a crisp, quiet `15sp` title (optional `12sp` subtitle & trailing action) with tight bottom gap. |
| `searchable_select_field.dart` | **Refine** | Add `errorText`, `48dp` minimum height (even compact variant wrapped in `48dp` hit area), dark-mode safe colors, hairline option rows instead of nested `AppCard.flat` cards, `Icons.check_rounded` checkmark. |
| `sticky_action_bar.dart` | **Refine** | Flat `surface` + `1px` top `borderSubtle` (no drop shadow), safe-area aware, optional `enabled` / `helperText`. |
| `app_skeleton.dart` | **Refine** | Theme-aware shimmer/pulse respecting `MediaQuery.disableAnimationsOf(context)` (static muted bar when reduced motion is enabled), hairline card skeletons matching actual row layout. |
| `empty_state.dart` | **Refine** | Add `EmptyState.error(message, onRetry)` factory for explicit API failure recovery! Clean monochrome outline icon, crisp sentence-case copy, `maxLines: 2` wrapping. |
| `operator_profile_sheet.dart` | **Refine** | Human-readable role labels (`Ops Director`, `Supervisor`, `Promoter`), Light / Dark / System theme segmented toggle, Sign Out confirmation clearing `ApiService.currentUser = null`, `OperatorHeaderButton` upgraded to `48×48dp` avatar tap target. |
| `quick_create_sheet.dart` | **Create** | Clean hairline modal bottom sheet triggered by the single `+` action button on Dashboard/Schedule/Badges/Stores, replacing the cluttered 6-button carousel. |
| `batch_calendar_grid.dart` | **Create** | Extracted multi-date calendar grid widget from `create_schedule_page.dart` with `44–48dp` cells, today ring, peak Thu–Sun indicator dot, tabular day numbers, RTL-safe week navigation. |
| `format_utils.dart` | **Create** | Safe formatters: `formatTimeSafe(String raw)`, `formatShiftRange(String start, String end)`, `formatRoleLabel(String role)`, `timeAwareGreeting(DateTime now)`, `appMotionDuration(BuildContext context, int ms)`. |

---

## 5. File Structure Map

**Create:**
- `timemaps_app/assets/fonts/` — `IBMPlexSans-{Regular,Medium,SemiBold,Bold}.ttf`, `JetBrainsMono-{Regular,Medium}.ttf` (copied from official open-source SIL OFL releases; verify licenses included).
- `timemaps_app/lib/utils/format_utils.dart`
- `timemaps_app/lib/widgets/app_bottom_nav.dart`
- `timemaps_app/lib/widgets/quick_create_sheet.dart`
- `timemaps_app/lib/widgets/batch_calendar_grid.dart`
- `timemaps_app/lib/widgets/kpi_strip.dart`
- `timemaps_app/test/theme_contrast_test.dart`
- `timemaps_app/test/format_utils_test.dart`
- `timemaps_app/test/rtl_smoke_test.dart`

**Modify:**
- `timemaps_app/pubspec.yaml` (register local fonts only — zero new packages)
- `timemaps_app/lib/main.dart` (wire `theme`, `darkTheme`, `themeMode` via `ValueListenableBuilder<ThemeMode>`, `supportedLocales`, RTL-friendly transitions)
- `timemaps_app/lib/theme/app_theme.dart`
- `timemaps_app/lib/services/api_service.dart` (optional `deliveryNotes` on `createDrop`, optional `collectionNotes` on `createCollection`, optional `ApiResult`/throw-free error tracking via `lastError` or nullable flags, clean demo login gating comment)
- All 16 screens in `timemaps_app/lib/screens/`
- All refined widgets in `timemaps_app/lib/widgets/` (and `widgets.dart` barrel export)
- `timemaps_app/lib/dev/overflow_gallery.dart` (update to test Light + Dark + `KpiStrip` + `StatusBadge` at `1.0`, `1.3`, `1.5` text scales + RTL)
- `timemaps_app/test/overflow_test.dart`, `timemaps_app/test/dashboard_layout_test.dart`, `timemaps_app/test/operations_menu_truncation_test.dart`

**Remove (after Task 3 verifies zero remaining references):**
- `timemaps_app/lib/widgets/liquid_glass.dart`

---

## 6. Bite-Sized Implementation Tasks

### Task 1: Bundle Swiss Fonts & Build `format_utils.dart`

**Files:**
- Create: `timemaps_app/assets/fonts/IBMPlexSans-{Regular,Medium,SemiBold,Bold}.ttf`
- Create: `timemaps_app/assets/fonts/JetBrainsMono-{Regular,Medium}.ttf`
- Modify: `timemaps_app/pubspec.yaml`
- Create: `timemaps_app/lib/utils/format_utils.dart`
- Test: `timemaps_app/test/format_utils_test.dart`

**Interfaces:**
- Produces:
  - `String formatTimeSafe(String raw)` — returns `HH:mm` or `raw` safely without throwing `RangeError`
  - `String formatShiftRange(String start, String end)` — returns `14:00 – 22:00` or `TBD`
  - `String formatRoleLabel(String role)` — maps `OPS_ADMIN` → `Ops Director`, `SUPERVISOR` → `Supervisor`, `PROMOTER` → `Promoter`
  - `String timeAwareGreeting(DateTime now)` — `<12`: `Good morning`, `<17`: `Good afternoon`, else `Good evening`
  - `Duration appMotionDuration(BuildContext context, int milliseconds)` — returns `Duration.zero` when `MediaQuery.disableAnimationsOf(context)` is true

- [ ] **Step 1: Download & verify SIL OFL fonts into `timemaps_app/assets/fonts/`** (check each file is a valid `.ttf` > 50KB and not HTML). Include `OFL.txt` alongside them.
- [ ] **Step 2: Register fonts in `timemaps_app/pubspec.yaml`:**

```yaml
flutter:
  uses-material-design: true
  assets:
    - assets/images/
  fonts:
    - family: IBMPlexSans
      fonts:
        - asset: assets/fonts/IBMPlexSans-Regular.ttf
          weight: 400
        - asset: assets/fonts/IBMPlexSans-Medium.ttf
          weight: 500
        - asset: assets/fonts/IBMPlexSans-SemiBold.ttf
          weight: 600
        - asset: assets/fonts/IBMPlexSans-Bold.ttf
          weight: 700
    - family: JetBrainsMono
      fonts:
        - asset: assets/fonts/JetBrainsMono-Regular.ttf
          weight: 400
        - asset: assets/fonts/JetBrainsMono-Medium.ttf
          weight: 500
```

- [ ] **Step 3: Write failing test `timemaps_app/test/format_utils_test.dart`:**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timemaps_app/utils/format_utils.dart';

void main() {
  test('formatTimeSafe handles valid, short, and empty strings without throwing', () {
    expect(formatTimeSafe('14:00:00'), '14:00');
    expect(formatTimeSafe('9:5'), '9:5');
    expect(formatTimeSafe(''), '—');
  });

  test('formatShiftRange joins safe times with en-dash', () {
    expect(formatShiftRange('14:00:00', '22:00:00'), '14:00 – 22:00');
    expect(formatShiftRange('', '22:00:00'), '— – 22:00');
  });

  test('formatRoleLabel maps backend enums to human labels', () {
    expect(formatRoleLabel('OPS_ADMIN'), 'Ops Director');
    expect(formatRoleLabel('SUPERVISOR'), 'Supervisor');
    expect(formatRoleLabel('PROMOTER'), 'Promoter');
    expect(formatRoleLabel('CUSTOM_ROLE'), 'Custom role');
  });

  test('timeAwareGreeting picks correct band by hour', () {
    expect(timeAwareGreeting(DateTime(2026, 12, 22, 8)), 'Good morning');
    expect(timeAwareGreeting(DateTime(2026, 12, 22, 14)), 'Good afternoon');
    expect(timeAwareGreeting(DateTime(2026, 12, 22, 20)), 'Good evening');
  });

  testWidgets('appMotionDuration honors disableAnimations', (tester) async {
    late Duration reduced;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Builder(
          builder: (context) {
            reduced = appMotionDuration(context, 200);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(reduced, Duration.zero);
  });
}
```

- [ ] **Step 4: Run test to verify failure:** `cd timemaps_app; flutter test test/format_utils_test.dart` → Expected: FAIL (missing `format_utils.dart`).
- [ ] **Step 5: Implement `timemaps_app/lib/utils/format_utils.dart`:**

```dart
import 'package:flutter/widgets.dart';

String formatTimeSafe(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '—';
  if (trimmed.length >= 5 && trimmed[2] == ':') {
    return trimmed.substring(0, 5);
  }
  return trimmed;
}

String formatShiftRange(String start, String end) {
  return '${formatTimeSafe(start)} – ${formatTimeSafe(end)}';
}

String formatRoleLabel(String role) {
  switch (role.trim().toUpperCase()) {
    case 'OPS_ADMIN':
      return 'Ops Director';
    case 'SUPERVISOR':
      return 'Supervisor';
    case 'PROMOTER':
      return 'Promoter';
    default:
      final clean = role.trim().toLowerCase().replaceAll('_', ' ');
      if (clean.isEmpty) return 'Operator';
      return '${clean[0].toUpperCase()}${clean.substring(1)}';
  }
}

String timeAwareGreeting(DateTime now) {
  final hour = now.hour;
  if (hour < 12) return 'Good morning';
  if (hour < 17) return 'Good afternoon';
  return 'Good evening';
}

Duration appMotionDuration(BuildContext context, int milliseconds) {
  final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  return reduce ? Duration.zero : Duration(milliseconds: milliseconds);
}
```

- [ ] **Step 6: Verify & commit:** `flutter pub get; flutter test test/format_utils_test.dart; flutter analyze` → Expected: PASS, 0 issues. Commit `feat(ui): bundle IBM Plex Sans & JetBrains Mono fonts and add safe format utils`.

---

### Task 2: Swiss Warm-Stone Design System (`AppTokens`, Light & Dark `ThemeData`)

**Files:**
- Modify: `timemaps_app/lib/theme/app_theme.dart`
- Modify: `timemaps_app/lib/main.dart`
- Test: `timemaps_app/test/theme_contrast_test.dart`

**Interfaces:**
- Produces:
  - `class AppTokens extends ThemeExtension<AppTokens>` with fields: `canvas`, `surface`, `surfaceSubtle`, `surfacePressed`, `borderSubtle`, `borderStrong`, `textPrimary`, `textSecondary`, `textMuted`, `inkPrimary`, `onInkPrimary`, `accent`, `onAccent`, `accentSoft`, `success`, `successSoft`, `warning`, `warningSoft`, `danger`, `dangerSoft`.
  - `extension AppTokensContext on BuildContext { AppTokens get tokens; }`
  - `final ValueNotifier<ThemeMode> appThemeMode = ValueNotifier<ThemeMode>(ThemeMode.system);`
  - `AppTheme.lightTheme` and `AppTheme.darkTheme` (both Material 3, using `IBMPlexSans` & `JetBrainsMono`, `AppTokens`, zero shadows on cards/buttons).
  - Kept temporary `AppColors` / `AppText` aliases mapped to light tokens so intermediate tasks compile cleanly before every screen swaps to `context.tokens` (removed/updated in Task 11).

- [ ] **Step 1: Write failing test `timemaps_app/test/theme_contrast_test.dart` verifying WCAG AA ≥ 4.5:1 on both Light & Dark tokens AND font size floor ≥ 11.0:**

```dart
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timemaps_app/theme/app_theme.dart';

double _channel(int v) {
  final s = v / 255.0;
  return s <= 0.04045 ? s / 12.92 : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
}

double _luminance(Color c) =>
    0.2126 * _channel(c.red) + 0.7152 * _channel(c.green) + 0.0722 * _channel(c.blue);

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void _verifyTokens(AppTokens t, String mode) {
  expect(_contrast(t.textPrimary, t.canvas), greaterThanOrEqualTo(4.5), reason: '$mode textPrimary/canvas');
  expect(_contrast(t.textSecondary, t.canvas), greaterThanOrEqualTo(4.5), reason: '$mode textSecondary/canvas');
  expect(_contrast(t.textMuted, t.surface), greaterThanOrEqualTo(4.5), reason: '$mode textMuted/surface');
  expect(_contrast(t.textMuted, t.surfaceSubtle), greaterThanOrEqualTo(4.5), reason: '$mode textMuted/surfaceSubtle');
  expect(_contrast(t.onInkPrimary, t.inkPrimary), greaterThanOrEqualTo(4.5), reason: '$mode onInk/ink');
  expect(_contrast(t.accent, t.accentSoft), greaterThanOrEqualTo(4.5), reason: '$mode accent/accentSoft');
  expect(_contrast(t.success, t.successSoft), greaterThanOrEqualTo(4.5), reason: '$mode success/successSoft');
  expect(_contrast(t.warning, t.warningSoft), greaterThanOrEqualTo(4.5), reason: '$mode warning/warningSoft');
  expect(_contrast(t.danger, t.dangerSoft), greaterThanOrEqualTo(4.5), reason: '$mode danger/dangerSoft');
}

void main() {
  test('Light and Dark AppTokens meet WCAG AA (>= 4.5:1)', () {
    _verifyTokens(AppTheme.lightTokens, 'light');
    _verifyTokens(AppTheme.darkTokens, 'dark');
  });

  test('AppText scale enforces 11sp minimum floor', () {
    expect(AppText.overline.fontSize, greaterThanOrEqualTo(11.0));
    expect(AppText.caption.fontSize, greaterThanOrEqualTo(11.0));
    expect(AppText.label.fontSize, greaterThanOrEqualTo(11.0));
  });
}
```

- [ ] **Step 2: Run test to verify failure:** `flutter test test/theme_contrast_test.dart`.
- [ ] **Step 3: Rewrite `timemaps_app/lib/theme/app_theme.dart`** with `AppTokens`, `lightTokens`, `darkTokens`, `AppTokensContext`, `AppTheme.lightTheme`, `AppTheme.darkTheme`, `AppRadius` (`xs=4`, `sm=6`, `md=10`, `lg=16`), `AppSpacing` (`xs=4`, `sm=8`, `md=12`, `lg=16`, `xl=24`, `xxl=32`), and `AppText` (`IBMPlexSans` / `JetBrainsMono`, `tabularFigures` on `mono` and `display`, `11sp` floor):

```dart
import 'package:flutter/material.dart';

final ValueNotifier<ThemeMode> appThemeMode = ValueNotifier<ThemeMode>(ThemeMode.system);

@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  final Color canvas;
  final Color surface;
  final Color surfaceSubtle;
  final Color surfacePressed;
  final Color borderSubtle;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color inkPrimary;
  final Color onInkPrimary;
  final Color accent;
  final Color onAccent;
  final Color accentSoft;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color danger;
  final Color dangerSoft;

  const AppTokens({
    required this.canvas,
    required this.surface,
    required this.surfaceSubtle,
    required this.surfacePressed,
    required this.borderSubtle,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.inkPrimary,
    required this.onInkPrimary,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.danger,
    required this.dangerSoft,
  });

  Color statusBorder(Color fg) => fg.withOpacity(0.22);

  @override
  AppTokens copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceSubtle,
    Color? surfacePressed,
    Color? borderSubtle,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? inkPrimary,
    Color? onInkPrimary,
    Color? accent,
    Color? onAccent,
    Color? accentSoft,
    Color? success,
    Color? successSoft,
    Color? warning,
    Color? warningSoft,
    Color? danger,
    Color? dangerSoft,
  }) =>
      AppTokens(
        canvas: canvas ?? this.canvas,
        surface: surface ?? this.surface,
        surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
        surfacePressed: surfacePressed ?? this.surfacePressed,
        borderSubtle: borderSubtle ?? this.borderSubtle,
        borderStrong: borderStrong ?? this.borderStrong,
        textPrimary: textPrimary ?? this.textPrimary,
        textSecondary: textSecondary ?? this.textSecondary,
        textMuted: textMuted ?? this.textMuted,
        inkPrimary: inkPrimary ?? this.inkPrimary,
        onInkPrimary: onInkPrimary ?? this.onInkPrimary,
        accent: accent ?? this.accent,
        onAccent: onAccent ?? this.onAccent,
        accentSoft: accentSoft ?? this.accentSoft,
        success: success ?? this.success,
        successSoft: successSoft ?? this.successSoft,
        warning: warning ?? this.warning,
        warningSoft: warningSoft ?? this.warningSoft,
        danger: danger ?? this.danger,
        dangerSoft: dangerSoft ?? this.dangerSoft,
      );

  @override
  AppTokens lerp(covariant ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    return AppTokens(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      surfacePressed: Color.lerp(surfacePressed, other.surfacePressed, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      onInkPrimary: Color.lerp(onInkPrimary, other.onInkPrimary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
    );
  }
}

extension AppTokensContext on BuildContext {
  AppTokens get tokens => Theme.of(this).extension<AppTokens>() ?? AppTheme.lightTokens;
}

abstract final class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;

  static const double screenH = 16.0;
  static const double screenHExpanded = 24.0;
  static const double cardPadCompact = 12.0;
  static const double cardPad = 16.0;
  static const double sectionGap = 20.0;
  static const double itemGap = 8.0;
  static const double minTouch = 48.0;
  static const double navClearance = 80.0;
}

abstract final class AppRadius {
  static const double xs = 4.0;
  static const double sm = 6.0;
  static const double md = 10.0;
  static const double lg = 16.0;

  // Compatibility aliases mapped to Swiss scale
  static const double card = md;
  static const double inner = sm;
  static const double input = sm;
  static const double iconBox = sm;
  static const double pill = xs;
  static const double sheet = lg;
}

abstract final class AppText {
  static const String sansFamily = 'IBMPlexSans';
  static const String monoFamily = 'JetBrainsMono';

  static const TextStyle display = TextStyle(
    fontFamily: sansFamily,
    fontSize: 22.0,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    height: 1.2,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const TextStyle titleLarge = TextStyle(
    fontFamily: sansFamily,
    fontSize: 18.0,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    height: 1.25,
  );

  static const TextStyle title = TextStyle(
    fontFamily: sansFamily,
    fontSize: 15.0,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    height: 1.3,
  );

  static const TextStyle bodyBold = TextStyle(
    fontFamily: sansFamily,
    fontSize: 14.0,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );

  static const TextStyle body = TextStyle(
    fontFamily: sansFamily,
    fontSize: 14.0,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );

  static const TextStyle bodySmall = TextStyle(
    fontFamily: sansFamily,
    fontSize: 13.0,
    fontWeight: FontWeight.w400,
    height: 1.4,
  );

  static const TextStyle label = TextStyle(
    fontFamily: sansFamily,
    fontSize: 12.0,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
    height: 1.25,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: sansFamily,
    fontSize: 11.5,
    fontWeight: FontWeight.w500,
    height: 1.3,
  );

  static const TextStyle overline = TextStyle(
    fontFamily: sansFamily,
    fontSize: 11.0,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.6,
    height: 1.2,
  );

  // Deprecated alias kept temporarily until Task 11 removes references
  static const TextStyle micro = overline;

  static const TextStyle mono = TextStyle(
    fontFamily: monoFamily,
    fontSize: 12.0,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.1,
    height: 1.3,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}
```

- Complete `AppTheme.lightTokens`, `AppTheme.darkTokens`, `AppTheme._buildTheme(Brightness brightness, AppTokens t)`, and keep temporary `AppColors` static consts pointing at `lightTokens` values (removing the 6 rainbow retailer hues and purple token, replacing `statusBorder` opacity to `0.22`).
- Update `main.dart` to wrap `MaterialApp` in `ValueListenableBuilder<ThemeMode>(valueListenable: appThemeMode, ...)` passing `theme: AppTheme.lightTheme`, `darkTheme: AppTheme.darkTheme`, `themeMode: mode`.
- [ ] **Step 4: Run tests & analyze:** `flutter test test/theme_contrast_test.dart; flutter analyze` → Expected: PASS, 0 issues.
- [ ] **Step 5: Commit:** `feat(theme): adopt Swiss warm-stone AppTokens with light & dark Material 3 themes`.

---

### Task 3: Core Flat Components & Replace `LiquidGlassNavBar`

**Files:**
- Create: `timemaps_app/lib/widgets/app_bottom_nav.dart`
- Create: `timemaps_app/lib/widgets/kpi_strip.dart`
- Create: `timemaps_app/lib/widgets/quick_create_sheet.dart`
- Modify: `timemaps_app/lib/widgets/app_card.dart`
- Modify: `timemaps_app/lib/widgets/app_button.dart`
- Modify: `timemaps_app/lib/widgets/app_screen_scaffold.dart`
- Modify: `timemaps_app/lib/widgets/status_badge.dart`
- Modify: `timemaps_app/lib/widgets/filter_pill.dart`
- Modify: `timemaps_app/lib/widgets/initials_avatar.dart`
- Modify: `timemaps_app/lib/widgets/section_header.dart`
- Modify: `timemaps_app/lib/widgets/widgets.dart`

**Interfaces:**
- Produces:
  - `class AppNavDestination { final IconData icon; final IconData activeIcon; final String label; }`
  - `class AppBottomNav extends StatelessWidget` (docked hairline `NavigationBar`, `64dp` + bottom safe inset, `surface` fill, `1px` top `borderSubtle`, `accentSoft` compact indicator with `6dp` radius)
  - `class AppNavRail extends StatelessWidget` (tablet `≥ 600dp` `NavigationRail`, `borderSubtle` trailing hairline)
  - `class KpiStripItem { final String label; final String value; final Color? valueColor; final bool isSelected; final VoidCallback? onTap; }`
  - `class KpiStrip extends StatelessWidget` (single bordered horizontal card split with `1px` vertical dividers, `tabularFigures`, zero `FittedBox`, minimum `56dp` height)
  - `Future<bool?> showQuickCreateSheet(BuildContext context)` (opens Swiss grouped bottom sheet launching all 6 creation screens + `OperationsMenuPage`, returns `true` when data changed)

- [ ] **Step 1: Implement `app_bottom_nav.dart`** using native Material 3 `NavigationBar` & `NavigationRail` styled with `context.tokens` (no `BackdropFilter`, no `TextOverflow.visible`, no gradient pill, ≥ 48dp touch areas, RTL-safe).
- [ ] **Step 2: Implement `kpi_strip.dart`** — a single flat hairline container with `Row` + `VerticalDivider` between items; wraps on `textScaler >= 1.4` or width `< 340dp` into a clean 2×2 hairline grid inside the *same* container (zero nested cards!).
- [ ] **Step 3: Implement `quick_create_sheet.dart`** — modal bottom sheet listing:
  - *Dispatch & Roster:* Batch Shift Scheduler, Morning Drop-off, Return Collection
  - *Access & Quality:* Security Badge Pass, Promoter Audit Scorecard
  - *Master Data:* New Campaign, New Store, Register Promoter
- [ ] **Step 4: Refine `app_card.dart`, `app_button.dart`, `app_screen_scaffold.dart`, `status_badge.dart`, `filter_pill.dart`, `initials_avatar.dart`, `section_header.dart`:**
  - `AppCard`: `color: t.surface`, `elevation: 0`, `Border.all(color: t.borderSubtle)`, `BorderRadius.circular(AppRadius.md)`, **zero shadows**. Add `AppCard.grouped(children: List<Widget>)` separating rows with `Divider(height: 1, color: t.borderSubtle)`.
  - `AppButton`: Remove `FittedBox` completely! Use `Flexible(child: Text(..., maxLines: 1, overflow: TextOverflow.ellipsis))`. Wrap compact buttons (`height < 48`) in `ConstrainedBox(constraints: const BoxConstraints(minHeight: AppSpacing.minTouch))` or `MaterialTapTargetSize.padded`. Primary = `t.inkPrimary` / `t.onInkPrimary`, Secondary = `t.surface` + `1px t.borderSubtle`, Destructive = `t.dangerSoft` + `t.danger`, Text = `t.accent`. Radius `AppRadius.sm` (`6dp`).
  - `AppScreenScaffold`: Remove `FittedBox` from title & subtitle. Add `floatingActionButton` slot and optional `bottomClearance` (`false` when docked `NavigationBar` sits below `Scaffold.body` instead of `extendBody: true`!). Use `EdgeInsetsDirectional.fromSTEB(...)`.
  - `StatusBadge`: Remove dot `boxShadow`. Remove fixed `height: 24` → use `constraints: const BoxConstraints(minHeight: 22)` + `padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3)`. Use `AppText.caption` (`11.5sp`, sentence case, NOT uppercase `10px`), `BorderRadius.circular(AppRadius.xs)` (`4dp`). Map colors from `context.tokens`.
  - `FilterPill`: Wrap in `ConstrainedBox(minHeight: 48)` interactive `InkWell` with `34dp` visual box inside (`BorderRadius.circular(AppRadius.sm)`), `AppText.label` (`12sp`). Selected = `t.inkPrimary` / `t.onInkPrimary`, Unselected = `t.surface` + `1px t.borderSubtle`.
  - `InitialsAvatar`: Monochrome stone `t.surfaceSubtle` + `1px t.borderSubtle` + `t.textSecondary` initials (`size * 0.36`, clamped `≥ 11.0`).
  - `SectionHeader`: Clean `AppText.title` + optional `AppText.caption` subtitle below + trailing action; remove default tinted `IconBox` + uppercase `microLabel`.
- [ ] **Step 5: Export new widgets in `widgets.dart` (temporarily leave `liquid_glass.dart` exported until Task 5 removes its last call site).**
- [ ] **Step 6: Verify & commit:** `flutter analyze` → 0 issues. Commit `feat(ui): add flat Swiss core components, AppBottomNav, KpiStrip, and QuickCreateSheet`.

---

### Task 4: Harden Input, Feedback, Skeleton, Empty/Error, & Profile Components

**Files:**
- Modify: `timemaps_app/lib/widgets/app_text_field.dart`
- Modify: `timemaps_app/lib/widgets/app_date_field.dart`
- Modify: `timemaps_app/lib/widgets/searchable_select_field.dart`
- Modify: `timemaps_app/lib/widgets/sticky_action_bar.dart`
- Modify: `timemaps_app/lib/widgets/app_skeleton.dart`
- Modify: `timemaps_app/lib/widgets/empty_state.dart`
- Modify: `timemaps_app/lib/widgets/operator_profile_sheet.dart`

- [ ] **Step 1: Upgrade `app_text_field.dart` & `app_date_field.dart`** to consume `context.tokens`, sentence-case `AppText.label` (`12sp`, `textSecondary`), `errorText` support, `48dp` minimum height, `EdgeInsetsDirectional`, `JetBrainsMono` for numeric/code inputs (optional `bool isMono = false`), and `autofillHints` passthrough on `AppTextField`.
- [ ] **Step 2: Upgrade `searchable_select_field.dart`:** add `String? errorText`, enforce `48dp` touch target on both standard & compact variants, replace nested `AppCard.flat` rows inside `_SearchableOptionsSheet` with clean `ListView.separated` hairline rows (`InkWell` + `Divider(height: 1)`), use `context.tokens` for dark mode support, and replace `BorderRadius.circular(AppRadius.input)` with `AppRadius.sm`.
- [ ] **Step 3: Upgrade `sticky_action_bar.dart`:** remove `AppShadows.raised`, use flat `t.surface` + `1px` top `t.borderSubtle` border, `EdgeInsetsDirectional`, and optional `disabledHint` line.
- [ ] **Step 4: Upgrade `app_skeleton.dart`:** use `context.tokens.surfaceSubtle` / `borderSubtle`, stop `AnimationController` repetition when `MediaQuery.maybeDisableAnimationsOf(context) == true`, and render realistic flat hairline skeleton rows matching store cards.
- [ ] **Step 5: Upgrade `empty_state.dart`:** add `EmptyState.error({required String message, required VoidCallback onRetry})` constructor using `Icons.error_outline_rounded` in `t.danger` and `AppButton.secondary(label: 'Retry', onPressed: onRetry)`. Wrap titles with `maxLines: 2` so long error messages never truncate.
- [ ] **Step 6: Upgrade `operator_profile_sheet.dart`:**
  - Replace raw `user?.role ?? 'OPS_ADMIN'` with `formatRoleLabel(...)`.
  - Add a **Theme** row using Material 3 `SegmentedButton<ThemeMode>` (`System` / `Light` / `Dark`) bound to `appThemeMode`.
  - Add a confirmation `AlertDialog` before signing out, explicitly calling `ApiService.currentUser = null` and `Navigator.pushAndRemoveUntil(..., (_) => false)`.
  - Turn `OperatorHeaderButton` into a clean `48×48dp` `IconButton` wrapping `InitialsAvatar` (with `tooltip: user?.name ?? 'Operator account'`).
- [ ] **Step 7: Verify & commit:** `flutter test test/searchable_select_test.dart; flutter analyze` → PASS, 0 issues. Commit `feat(ui): harden inputs, skeletons, error empty states, and profile theme switcher`.

---

### Task 5: Redesign `OpsDashboardScreen` & Remove `liquid_glass.dart`

**Files:**
- Modify: `timemaps_app/lib/screens/ops_dashboard_screen.dart`
- Modify: `timemaps_app/lib/widgets/widgets.dart` (remove `liquid_glass.dart` export)
- Delete: `timemaps_app/lib/widgets/liquid_glass.dart`

- [ ] **Step 1: Replace `LiquidGlassNavBar` & `extendBody: true` with responsive shell:**
  - On `MediaQuery.sizeOf(context).width >= 600`: `Row([AppNavRail(...), VerticalDivider(width: 1), Expanded(child: PageView(...))])`.
  - On `< 600`: `Scaffold(body: PageView(...), bottomNavigationBar: AppBottomNav(...))` with `extendBody: false` so lists never hide behind floating glass.
- [ ] **Step 2: Implement the Above-the-Fold Blueprint (Section 3):**
  - Clean `AppBar`: Title `"Live Ops"`, single concise date subtitle (`"Today · Wed, 22 Dec"`), actions: Search toggle (`Icons.search_rounded`, `48dp`), `+` quick create (`Icons.add_rounded`, `48dp`, calls `showQuickCreateSheet`), and `OperatorHeaderButton` (`48dp`). Add `"Today"` text pill when `_selectedDate != today`.
  - Expandable inline search field (visible only when `_searchOpen` or `_searchQuery.isNotEmpty`), with `250ms` `Timer` debounce.
  - Slim `60dp` horizontal date strip (`_stripDays`): day abbreviation (`11sp` sentence-case), tabular day number (`15sp` `w600`), subtle `5dp` dot (or tabular count badge `11sp` only when `count > 0` — never `"—"` or `"1 Cmp"`). Extract `final now = DateTime.now()` once outside `itemBuilder`!
  - Single-row `KpiStrip` (`Stores`, `Staff`, `Drops`, `Collect`) with `tabularFigures`.
  - Compact horizontal emirate `FilterPill` strip.
  - **Lazy `SliverList.separated`** rendering flat hairline `AppCard` store cards (`_buildLiveStoreCard`) — **removing `shrinkWrap: true`!**
  - Each store card: store name (`AppText.title`) + `InitialsAvatar(size: 36)`; single metadata line (`Chain · Emirate · Lead: Name` — NO duplicate emirate badge!); hairline divider per campaign; promoter row with name, monospace shift range (`formatShiftRange`), break note, and compact `48×48dp` Call / WhatsApp / Audit icon buttons with tooltips.
  - Real network error handling: track `String? _loadError` in state (if `ApiService` throws or fails) and render `EmptyState.error(message: ..., onRetry: _loadDashboardData)`.
- [ ] **Step 3: Verify zero references to `liquid_glass.dart` (`Select-String -Pattern 'LiquidGlass|GlassCard|AmbientMeshBackground|liquid_glass' -Path timemaps_app/lib/**/*.dart`), delete `liquid_glass.dart`, and remove export from `widgets.dart`.**
- [ ] **Step 4: Run tests & analyze:** `flutter analyze; flutter test test/dashboard_layout_test.dart` (update `dashboard_layout_test.dart` in Task 12 if needed for any mock/timeout behavior).
- [ ] **Step 5: Commit:** `feat(dashboard): Swiss minimalist above-the-fold OpsDashboardScreen and remove LiquidGlass`.

---

### Task 6: Redesign `TimeMapCalendarScreen`, `BadgeTrackerScreen`, & `StoreManagementScreen`

**Files:**
- Modify: `timemaps_app/lib/screens/timemap_calendar_screen.dart`
- Modify: `timemaps_app/lib/screens/badge_tracker_screen.dart`
- Modify: `timemaps_app/lib/screens/store_management_screen.dart`

- [ ] **Step 1: `timemap_calendar_screen.dart`:**
  - Replace bulky segmented pill box with crisp Material 3 hairline underline `TabBar` (`Timeline`, `Matrix`, `Export`).
  - Timeline tab: lazy `SliverList.separated`, safe `formatShiftRange(p.startTime, p.endTime)`, no duplicate emirate badge, monospace shift pill (`surfaceSubtle`, `4dp` radius, `11.5sp`).
  - Matrix tab: replace raw `DataTable` with a **pinned-left-column grid** (`Row([SizedBox(width: 152, child: storeColumn), Expanded(child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: matrixColumns))])`) so store names stay visible while scrolling dates horizontally! Cells use compact tabular shift counts (`2`, `1`, `·`) tinted in `accentSoft` — zero cramped `"1 Shift"` badges.
  - Export tab: display accurate total roster metadata (not filtered matrix counts), honest error message via `SnackBar` if `launchUrl` fails, and flat hairline layout.
- [ ] **Step 2: `badge_tracker_screen.dart`:**
  - **Fix KPI bug:** fetch unfiltered badges once into `_allBadges`, compute `hrCount`, `securityCount`, `readyCount`, `approvedCount` from `_allBadges`, and apply `_selectedFilter` + debounced (`250ms`) `_searchQuery` in memory so tapping a stage KPI never zeros out sibling counts!
  - Render stage counts in `KpiStrip`.
  - Replace tiny `Advance Stage` `PopupMenuButton` with a `48dp`-target `"Update"` outlined button opening a clean modal bottom sheet allowing status change + optional `badgeNumber` & `notes` edits, showing a loading spinner, handling `false` API returns with a real `danger` SnackBar + Retry, and updating `_allBadges` on success.
  - Fix 3-segment progress bar labels to `11sp` sentence-case (`HR`, `Security`, `Pass`). Convert badge list to lazy `SliverList.separated`.
- [ ] **Step 3: `store_management_screen.dart`:**
  - **Fix `'All'` sorting bug:** `return ['All', ...(chains.toList()..sort())];`
  - Move Search + Chain/Emirate selectors into a flat hairline bar (not nested card). Show `"Reset"` text button only when a filter is active.
  - Convert store list to lazy `SliverList.separated`.
  - Clean card: store name + mono `#code` tag; `Chain · Emirate · City`; subtle hairline divider; 2-col metadata (`Field lead` / `SMN`); bottom row with branch manager + `48×48dp` Call `IconButton` + `Edit` secondary button.
- [ ] **Step 4: Verify & commit:** `flutter analyze`. Commit `feat(tabs): redesign schedule matrix, badge tracker (fix KPI counts), and store directory`.

---

### Task 7: Redesign `SupervisorHubScreen`, `PromoterHomeScreen`, & `OperationsMenuPage`

**Files:**
- Modify: `timemaps_app/lib/screens/supervisor_hub_screen.dart`
- Modify: `timemaps_app/lib/screens/promoter_home_screen.dart`
- Modify: `timemaps_app/lib/screens/operations_menu_page.dart`

- [ ] **Step 1: `supervisor_hub_screen.dart`:**
  - Flat profile card with `InitialsAvatar`, name, `formatRoleLabel(supervisor.role)`, single `StatusBadge`, hairline 3-col `KpiStrip` (`Stores`, `Drops`, `Collections`).
  - Crisp hairline underline `TabBar` (`Inspections`, `Logistics`).
  - **Fix H3/H1/H9:** Track `Set<int> _pendingDropIds` / `_pendingCollectionIds`; require confirmation dialog before marking Delivered / Collected; show spinner on button while awaiting API; show real `danger` SnackBar on failure; offer **Undo** action on success (`updateDropStatus(id, 'PENDING')`).
  - **Fix dishonest copy:** `_captureStandPhoto` displays `"Photo saved locally for ${store.storeName}. Cloud upload not yet enabled."` until storage upload API exists.
  - **Fix sign-out:** Confirmation `AlertDialog`, clear `ApiService.currentUser = null`, clear nav stack via `pushAndRemoveUntil`.
  - Remove duplicate `emirate` badge; enforce `48×48dp` Call/WhatsApp icons; guard `startTime`/`endTime` with `formatShiftRange`.
- [ ] **Step 2: `promoter_home_screen.dart`:**
  - Use `timeAwareGreeting(DateTime.now())` instead of hardcoded `"Good Morning"`.
  - Remove silent fallback assigning another promoter's shift (`lines 58-63`): if no shift matches, render a clean `EmptyState(icon: Icons.event_busy_outlined, title: 'No shift assigned today', description: 'Contact your supervisor if you expect a shift today.')` with a Call Supervisor button if available.
  - Add confirmation bottom sheet before clocking out (`End shift?`) so accidental taps don't end a shift. Remove rocket emoji and exclamation hype.
  - Safe `formatShiftRange`, `48dp` checklist row tap targets, `48×48dp` Call/WhatsApp buttons, sign-out confirmation clearing `ApiService.currentUser = null`.
- [ ] **Step 3: `operations_menu_page.dart`:**
  - Replace nested `AppCard` + `IconBox` + `StatusBadge` rows with 3 clean `AppCard.grouped` sections (`Logistics & Dispatch`, `Scheduling & Compliance`, `Master Data`) using crisp monochrome icons, `AppText.bodyBold` titles, `AppText.caption` 1-line subtitles, hairline dividers, and RTL-safe `Icons.chevron_right_rounded` (auto-mirrored via `Directionality` or `Icons.arrow_forward_ios_rounded`).
  - Remove duplicate `"Operator Login / Switch Role"` section (handled inside `OperatorProfileSheet`).
- [ ] **Step 4: Verify & commit:** `flutter test test/operations_menu_truncation_test.dart; flutter analyze` (update test assertions if `"Account & Authentication"` was checked — none of the 6 asserted titles change). Commit `feat(field): harden supervisor, promoter, and grouped operations menu screens`.

---

### Task 8: Redesign `LoginScreen` (Clean Form + Dart-Define Demo Gating)

**Files:**
- Modify: `timemaps_app/lib/screens/login_screen.dart`

- [ ] **Step 1: Add compile-time demo gating constant:**

```dart
const bool _kEnableDemoPersonas = bool.fromEnvironment(
  'ENABLE_DEMO_PERSONAS',
  defaultValue: !kReleaseMode,
);
```

- [ ] **Step 2: Strip pre-filled credentials and fake badge:**
  - Initialize `_emailController = TextEditingController()` and `_passwordController = TextEditingController()` (empty by default in ALL builds).
  - Remove `'74+ Retail Stores Synchronized'` `StatusBadge` and `'IML Operations Hub • Enterprise Field Logistics'` footer slogan.
- [ ] **Step 3: Clean Swiss layout:**
  - Centered `ConstrainedBox(maxWidth: 400)`.
  - Logo mark adapting automatically to Light/Dark (`iml_logo_dark.png` in light, `iml_logo_white.png` in dark).
  - Title `"IML Ops"`, subtitle `"Field Operations Platform"`.
  - Flat `AppCard` containing `AutofillGroup` with `AppTextField` (`autofillHints: [AutofillHints.email]`, inline `_emailError`), password `AppTextField` (`autofillHints: [AutofillHints.password]`, `48×48dp` visibility toggle, inline `_passwordError`), inline error banner if auth fails, and full-width `AppButton(label: 'Sign in', ...)`.
  - Only when `_kEnableDemoPersonas` is `true`: render ONE subtle `AppButton.text(label: 'Use demo account', ...)` below the card that opens a clean hairline modal bottom sheet listing the 4 demo personas. Selecting a persona fills the fields and closes the sheet (never pre-filling in release builds!).
- [ ] **Step 4: Verify & commit:** `flutter analyze`. Verify both `flutter test` and release build tree-shake flag (`dart-define=ENABLE_DEMO_PERSONAS=false`). Commit `feat(auth): minimalist login screen with inline validation and release-safe demo gating`.

---

### Task 9: Wire Dropped Fields in `ApiService` & Harden `create_drop_page.dart` + `create_collection_page.dart`

**Files:**
- Modify: `timemaps_app/lib/services/api_service.dart:702-727,783-808`
- Modify: `timemaps_app/lib/screens/create_drop_page.dart`
- Modify: `timemaps_app/lib/screens/create_collection_page.dart`

- [ ] **Step 1: Add optional `String? deliveryNotes` to `ApiService.createDrop` and `String? collectionNotes` to `ApiService.createCollection`:**

```dart
static Future<bool> createDrop({
  required int projectId,
  required int storeId,
  required int supervisorId,
  required String scheduledDate,
  required String itemsManifest,
  String? deliveryNotes,
}) async {
  // include in jsonEncode:
  if (deliveryNotes != null && deliveryNotes.trim().isNotEmpty)
    'delivery_notes': deliveryNotes.trim(),
}

static Future<bool> createCollection({
  required int projectId,
  required int storeId,
  required int supervisorId,
  required String scheduledDate,
  required String itemsToCollect,
  String? collectionNotes,
}) async {
  // include in jsonEncode:
  if (collectionNotes != null && collectionNotes.trim().isNotEmpty)
    'collection_notes': collectionNotes.trim(),
}
```

- [ ] **Step 2: Update `create_drop_page.dart`:**
  - Start `_manifestController` **empty** (move default example into `hint`).
  - Pass `deliveryNotes: _composeDeliveryNotes()` combining `'Priority: $_priority'` + optional `_accessNotesController.text.trim()`.
  - Remove bloated top guidance banner (subtitle covers it).
  - Add inline error text (`_projectError`, `_storeError`, `_supervisorError`, `_manifestError`) instead of submit-only SnackBar.
  - Format supervisor option subtitle with `formatRoleLabel(u.role)` instead of raw `u.role`.
  - Swap nested `AppCard.flat` store preview to a compact hairline caption line; upgrade quick-add manifest chips to `48dp`-hit toggleable chips.
- [ ] **Step 3: Update `create_collection_page.dart` identically:**
  - Start `_itemsController` **empty** (move example to `hint`).
  - Pass `collectionNotes: _composeCollectionNotes()` combining `'Depot: $_destinationDepot'` + optional `_teardownNotesController.text.trim()`.
  - Inline errors, `formatRoleLabel`, remove bloated banner, `48dp` chips.
- [ ] **Step 4: Verify & commit:** `flutter analyze`. Commit `fix(logistics): persist drop priority/access and collection depot/notes with inline validation`.

---

### Task 10: Extract `BatchCalendarGrid` & Polish Remaining 5 Creation/Audit Forms

**Files:**
- Create: `timemaps_app/lib/widgets/batch_calendar_grid.dart`
- Modify: `timemaps_app/lib/screens/create_schedule_page.dart`
- Modify: `timemaps_app/lib/screens/create_badge_page.dart`
- Modify: `timemaps_app/lib/screens/create_store_page.dart`
- Modify: `timemaps_app/lib/screens/create_project_page.dart`
- Modify: `timemaps_app/lib/screens/create_promoter_page.dart`
- Modify: `timemaps_app/lib/screens/promoter_audit_page.dart`

- [ ] **Step 1: Create `batch_calendar_grid.dart`** with month switcher (`48×48dp` RTL-safe previous/next buttons), weekday headers (`11sp` sentence-case with subtle `accent` dot under Thu–Sun peak days), `44–48dp` day cells (`inkPrimary` selected, `accent` `1.5px` ring on today, `tabularFigures`), and clean hairline quick-select row (`Peak Thu–Sun`, `All days`, `Clear`).
- [ ] **Step 2: Simplify `create_schedule_page.dart`:** use `BatchCalendarGrid`, remove top guidance banner, use inline error messages when campaign/store/dates missing, remove nested store preview box, enforce `48dp` hit height on shift/break preset chips & start/end time tiles, and replace `"Confirm Shifts (N)"` loading text cleanly.
- [ ] **Step 3: Harden `create_badge_page.dart`:** default `_submittedByController` from `ApiService.currentUser?.name ?? ''` (not hardcoded `'Operations Lead'`), remove top banner, add inline required errors, remove `🪪` emoji & exclamation from snackbar.
- [ ] **Step 4: Harden `create_store_page.dart`:** inline required error on `storeName`, preserve `widget.storeToEdit` chain cleanly if `_loadChains()` completes later, remove `🏪` emoji from snackbar.
- [ ] **Step 5: Harden `create_project_page.dart`:** inline errors for `name`, `client`, and **`endDate < startDate`** (auto-shift `_endDate` if `_startDate` moves after it, plus explicit inline error guard). Fix chain/client sort helper. Remove `🚀` emoji from snackbar.
- [ ] **Step 6: Harden `create_promoter_page.dart`:** inline errors for `name`, `phone`, and non-empty malformed `email`. Replace `FilterPill` gender selector with Material 3 `SegmentedButton<String>`. Remove `👤` emoji from snackbar.
- [ ] **Step 7: Harden `promoter_audit_page.dart`:** initialize `_grooming = 0`, `_pitch = 0`, `_engagement = 0`, `_punctuality = 0`, and `_feedbackController` empty (with helpful `hint`). Disable `Submit Scorecard` until all 4 criteria are scored (`1..5`), updating `summaryText` to `'Rate all 4 criteria ($scoredCount/4)'`. Use `48dp`-tall rating buttons, `Icons.star_rounded` (ZERO `⭐` emojis anywhere!), and `context.tokens`.
- [ ] **Step 8: Verify & commit:** `flutter analyze`. Commit `feat(forms): extract BatchCalendarGrid, enforce honest audit defaults, inline validation, and remove emojis`.

---

### Task 11: Final Token Sweep, RTL Migration & Dead Alias Cleanup

**Files:**
- Modify: any remaining references across `timemaps_app/lib/`
- Verify via `Select-String` scans

- [ ] **Step 1: Sweep all 39 hardcoded LTR patterns** across the 16 files listed in Section 1.3 (`EdgeInsets.only(left:/right:)` → `EdgeInsetsDirectional.only(start:/end:)`, `EdgeInsets.fromLTRB` → `EdgeInsetsDirectional.fromSTEB`, `Alignment.centerLeft/Right` → `AlignmentDirectional.centerStart/End`, `BorderRadius.horizontal` → `BorderRadiusDirectional.horizontal`, `Positioned(left:/right:)` → `PositionedDirectional(start:/end:)`, explicit back arrows → `BackButton`).
- [ ] **Step 2: Sweep any leftover `FittedBox`, `Colors.white`, `Color(0x`, `fontSize:` < `11`, `AppText.micro`, or emoji characters** across `timemaps_app/lib/screens/` and `timemaps_app/lib/widgets/`. Replace remaining hardcoded colors with `context.tokens` so Dark Mode has zero blinding white flashes or illegible dark text!
- [ ] **Step 3: Check `arabic.dart`:** move/delete unused sample `timemaps_app/lib/arabic.dart` only if confirmed unused (`Select-String` check).
- [ ] **Step 4: Run automated grep gate:**

```powershell
Select-String -Path c:\ops\timemaps_app\lib\screens\*.dart,c:\ops\timemaps_app\lib\widgets\*.dart -Pattern 'FittedBox|BackdropFilter|ImageFilter|LinearGradient|AppText\.micro|LiquidGlass|🚀|⭐|🏪|👤|🪪'
```
Expected: **0 matches**.

- [ ] **Step 5: Commit:** `refactor(ui): complete token sweep, RTL directional migration, and zero-legacy-style gate`.

---

### Task 12: Automated Testing, RTL/Dark Verification & Emulator Visual Pass

**Files:**
- Modify: `timemaps_app/lib/dev/overflow_gallery.dart`
- Modify: `timemaps_app/test/overflow_test.dart` (expand to `textScales = [1.0, 1.3, 1.5]` and both `AppTheme.lightTheme` & `AppTheme.darkTheme`)
- Modify: `timemaps_app/test/dashboard_layout_test.dart` (include `width = 320, 360, 840` tablet rail check)
- Create: `timemaps_app/test/rtl_smoke_test.dart`

- [ ] **Step 1: Write `timemaps_app/test/rtl_smoke_test.dart`** pumping `OpsDashboardScreen`, `OperationsMenuPage`, `LoginScreen`, and `OverflowGalleryScreen` wrapped in `Directionality(textDirection: TextDirection.rtl, child: ...)` at `360×800`, asserting zero overflow/exceptions.
- [ ] **Step 2: Run full test & analyzer suite:**

```powershell
cd c:\ops\timemaps_app
flutter analyze
flutter test
```
Expected: `No issues found!` and **100% tests PASS** (Light + Dark + `320/360/390/430/840px` + `1.0/1.3/1.5` text scale + RTL).

- [ ] **Step 3: Capture live emulator verification screenshots (light, dark, font_scale 1.3, restore 1.0):**

```powershell
# Phone light mode
adb exec-out screencap -p > c:\ops\timemaps_app\docs\qa_light_dashboard.png

# Phone dark mode
adb shell cmd uimode night yes
adb exec-out screencap -p > c:\ops\timemaps_app\docs\qa_dark_dashboard.png

# Phone font_scale 1.3 check
adb shell cmd uimode night no
adb shell settings put system font_scale 1.3
adb exec-out screencap -p > c:\ops\timemaps_app\docs\qa_scale13_dashboard.png

# Restore defaults
adb shell settings put system font_scale 1.0
```
Visually verify in captured PNGs:
1. First live store card visible **above the fold** on `360×800`.
2. Zero clipped/truncated labels at `font_scale 1.3`.
3. Dark mode surfaces/borders/text are calm warm-charcoal with zero white flashes.
4. Bottom `NavigationBar` renders crisply above system gesture bar.
5. Note in QA summary whether evidence came from an emulator or physical device.

- [ ] **Step 4: Commit:** `test(qa): add dark mode, 1.5x text scale, tablet rail, and RTL smoke tests`.

---

## 7. Self-Review Checklist
- **Scope match:** Covers `timemaps_app/` only (matches A1), Swiss warm-stone matching `server/public/index.html` (matches A2), Light + Dark + Arabic/RTL readiness + Login demo gating resolving both A3 selections cleanly.
- **No placeholders:** Zero `TBD`/`TODO` items; every API column (`delivery_notes`, `collection_notes`, `timemap_schedules.notes`) verified against `schema_neon.sql` and `migrate_schema_v2.py`.
- **Contrast verified:** All 18 Light/Dark pairs checked mathematically via luminance formula (≥ 4.84:1; old `textMuted` 2.56:1 eliminated).
- **Exact paths:** Every referenced file and line number verified against commit `f8ee18a`.
- **Zero dependency bloat:** Uses only bundled SIL OFL fonts + existing packages in `pubspec.yaml`.
