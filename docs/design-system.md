# bener.in Mobile Design System

bener.in helps people find repair services and keep using the things they own. Its Android identity follows the website's leaf and wordmark, repair-first message, Indonesian terminology, and clear type hierarchy. The light theme uses warm paper, white surfaces, forest green, and restrained elevation. Engraving is reserved for optional brand imagery on open space.

## Color and contrast

`lib/theme/app_colors.dart` defines brand colors and semantic roles. `AppTheme.light` maps the roles to Material. Read `Theme.of(context).colorScheme` in screens. Use the shared semantic status colors for domain states that Material does not define.

| Role | Token and value |
| --- | --- |
| Primary actions, focus | Deep Forest `#223225`, white on primary |
| Secondary accents and progress | Natural Moss `#5D765D`, white on secondary |
| Selected navigation, tags and text selection | Soft Sage `#A6B79C` with Deep Forest |
| Quiet containers | Moss Mist `#DFE3D3` with Deep Forest |
| Main text | Near Black `#090D0A` |
| Scaffold and card surfaces | Web Paper `#F5F6F0` and White `#FFFFFF` |
| Muted and unselected text | `#4E5E50` |
| Input boundary, decorative divider | Natural Moss `#5D765D` and Web Line `#D9DDD0` |
| Disabled | `#546253` on Moss Mist |
| Error, warning, success, information | `#8E352E` on `#F9E7E3`, `#674907` on `#F6EDCE`, `#24533C` on `#E1EEDC`, `#2F5365` on `#E5EEF2` |

Approved normal-text pairings include Deep Forest on Moss Mist (10.36:1), Deep Forest on Soft Sage (6.37:1), Near Black on Moss Mist (14.96:1), and white on Natural Moss (4.98:1) or Deep Forest (13.54:1). Natural Moss on Moss Mist (3.81:1) is suitable for large text, icons and the progress bar. Body text on Moss Mist uses Deep Forest or Near Black. Aim for at least 4.5:1 for body text and 3:1 for required non-text cues and large text. Decorative dividers carry no state by themselves. Pair status, errors and selection with text, an icon or an accessible indicator. [WCAG 2.2 text contrast](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html) · [WCAG 2.2 non-text contrast](https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html)

## Typography, spacing and shape

Space Grotesk is bundled with Regular 400, Medium 500 and Bold 700. Use the Material `TextTheme` roles instead of setting families or font sizes in individual pages.

| Use | Role | Size/line height | Weight |
| --- | --- | --- | --- |
| Hero metric or headline | `displaySmall` | 36/44 | 700 |
| Page title | `headlineSmall` | 28/36 | 700 |
| Section heading | `titleLarge` | 20/28 | 700 |
| Card title | `titleMedium` | 16/22 | 700 |
| Primary body, field label | `bodyLarge` | 16/24 | 400 |
| Supporting body | `bodyMedium` | 14/20 | 400 |
| Helper and validation | `bodySmall` | 12/16 | 400 |
| Button / navigation label | `labelLarge` / `labelMedium` | 14/20 and 12/16 | 700 and 500 |

`AppSpacing` supplies 4, 8, 12, 16, 20, 24 and 32 dp. `ModulePage` uses 20 dp horizontal padding, 16 dp on narrow layouts, and a 600 dp content width cap. Inputs and buttons use a 12 dp radius. Cards, detail groups, and dialogs use a 16 dp radius. Buttons and navigation targets use at least 48 × 48 dp. Keep OS text scaling active, let Indonesian copy wrap, use scrollable page bodies, and avoid fixed-height content cards.

## Components and screen patterns

- Use `FilledButton` for the main action, `OutlinedButton` for a secondary or retry action, and `TextButton` for low-emphasis actions. Let the Material theme provide shape, state styling and minimum size.
- Use labeled `TextFormField` widgets with an inline field error and an explicit focused border. Use `ModuleState` for a request-level error and keep the existing submit handler.
- Use `Card` with `ListTile` for selectable rows. Use a padded single-level card for grouped details and static repair rows. Preserve the category illustration where a registered business already provides a supported service category. The generic storefront icon covers the other categories.
- The shell owns the bener.in app bar and the role-specific destinations described in [Mobile experience](mobile-experience.md). It uses Material `NavigationBar` at normal widths and text scales. At narrow widths or larger text, the same destinations wrap into full-size text controls. Detail routes have their own app bar and back button.
- Wrap module content in `ModulePage` for the safe area, responsive padding, headings and scroll. Use `ApiPanel` for one request with loading, error, retry and optional empty handling. Keep a concise Indonesian empty message specific to the task. Provide a retry only when the existing operation can be called again.

```dart
ModulePage(
  title: 'Permintaan Reparasi',
  description: 'Lihat permintaan yang terkait dengan akunmu.',
  children: [
    ApiPanel<List<ApiJson>>(
      load: api.repairs,
      isEmpty: (repairs) => repairs.isEmpty,
      emptyMessage: 'Belum ada permintaan reparasi.',
      builder: buildRepairList,
    ),
  ],
)
```

### Repair statuses

Use `RepairStatusBadge(status: repair['status']?.toString())`. It reads a display value only. The source of machine values is Django `repair/models.py`.

| API value | Label | Color family and icon |
| --- | --- | --- |
| `pending` | Menunggu | Warning, clock |
| `accepted` | Diterima | Sage, circled check |
| `rejected` | Ditolak | Error, blocked |
| `cancelled` | Dibatalkan | Neutral, circled cross |
| `in_progress` | Sedang diperbaiki | Information, wrench |
| `completed` | Selesai | Success, completed check |
| `unable_to_repair` | Tidak dapat diperbaiki | Warning, warning triangle |
| Missing or future value | Status belum dikenal | Neutral, question mark |

## Adoption by module owners

- **A · Hisyam.** Keep authentication behavior in the existing page/service. New forms should use Material inputs and actions, with inline validation and `ModuleState` for service errors.
- **C · Hafizh.** Use the same partner detail surface, title and information spacing. Reuse `RepairCategoryIcon` for the registered partner's service visuals. Keep the registered business identifier in the existing handoff.
- **D · Dave.** Use `ApiPanel` for list state and `Card` + `ListTile` for the current selectable-list pattern. Keep registered partner and external OSM markers distinguishable with text or icon and preserve their source-specific IDs.
- **E · Aufa.** Use Material cards, the existing progress style and status indicators that pair text with an icon. Drive values, badge names and progression from the approved API contract.

Use semantic color roles and shared spacing instead of screen-level hex literals and one-off visual constants. Extend an existing widget or Material style when another screen needs the same behavior. Move additions into shared code once there is an identified consumer.

## Reference for the later mobile Figma design

The current app opens Beranda. Jelajahi shows the registered-partner list and a result opens Profil Mitra. Akun contains the existing login and signed-in identity summary, Reparasi or Permintaan shows the role-scoped list, and Impact shows the customer dashboard with badge progress. Start future Android frames from this shell and these content states. Include loading, retry and empty views and a large-text example. Use the existing Figma web hierarchy and the attached Moss Light reference as visual inputs. The Android Figma deliverable is pending. [Existing web design](https://www.figma.com/design/SlrTDgk61cUD1ifEvUEPfL/bener.in-%7C-Web-Design-System?node-id=44-4102)

## Asset provenance

Space Grotesk 2.0.0 is from Florian Karsten's official release. The original SIL Open Font License 1.1 is shipped in `assets/fonts/OFL.txt`. The wordmark and leaf belong to the bener.in group. The leaf is adapted from `templates/base.html` in Django for the app bar and Android launcher. The four category images in `assets/brand/categories/` derive from the group's SVG symbols in `templates/index.html`. The launcher uses Android adaptive resources plus all five existing legacy densities. [Space Grotesk release and license](https://github.com/floriankarsten/space-grotesk/releases/tag/2.0.0)

## Soft Editorial repair patterns

Use immersive headers for Repair Detail and the Mitra overview. A solid Deep Forest surface carries the actual item or task context. The overlapping card stays in normal layout flow with a forest backdrop behind its upper portion, so the surface grows with text without fixed positioning. Keep shadows soft and local to the overlapping surface.

The pill action bar uses the shared FilledButton theme and the system safe area. Submission and editing actions remain above the keyboard, with the form scrolling separately. Detail has a primary action only when it has a useful server-authorized action. Destructive decisions use an explicit confirmation dialog.

The stage legend highlights the current successful lifecycle stage and only marks other stages if a recorded event establishes them. It shows no completion percentage. The vertical timeline presents stored events from newest to oldest with status text, icons, date, actor and reason when available. Terminal unsuccessful outcomes use their dedicated status rather than the successful stages.

Category labels, stage labels and filters wrap or flow on narrow screens. Preserve text scaling and use standard Material focus and navigation transitions. Keep the layered composition off unrelated module screens unless the owner needs it.
