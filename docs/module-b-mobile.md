# Module B Mobile

Module B handles repair requests from registered partner discovery through tracking, pending customer edits and cancellation, and decisions by the assigned repair partner. It uses the existing M3 Django API and the shared bener.in session.

## Customer and Mitra journeys

- **Customer.** Open Reparasi and choose **Ajukan reparasi**, then select an active registered Mitra in Jelajahi. The existing Profil Mitra provides the handoff. Guests sign in through Akun and return to the selected partner's form if they sign in as a Customer. Enter a category, item name and damage description, review the summary, then submit. The confirmation opens the actual new repair or returns to the overview.
- **Tracking.** Beranda and Reparasi open the same detail screen. View the current status, complete description, registered partner and recorded history. Edit or cancel when the server permits it. Cancelled requests stay in the list.
- **Mitra.** Beranda prioritizes pending assigned work. Permintaan shows decision, active and history groups in that order. Open a detail to accept, reject, start, complete or mark a repair unable to be repaired when offered by the server. Rejection and failure require a reason.

## Screens and API mapping

| Screen | Operation and state |
| --- | --- |
| Beranda and Repair overview, `home_page.dart` and `repair_requests_page.dart` | `GET /api/v1/repairs/?scope=all` provides the shared first page, a preview that prioritizes open work across the account, and Mitra status totals. Status filters are applied by the server. **Muat lagi** requests the next page with the same `scope` and `before` cursor. Unknown states stay available in Semua and Riwayat. |
| Jelajahi and Profil Mitra | The existing discovery list passes the registered ID to `GET /api/v1/mitra/{id}/`. Only an active registered detail with a matching ID exposes the Customer submission handoff. |
| Submission and confirmation, `repair_form_page.dart` | `POST /api/v1/repairs/` sends category, name, description and registered `mitra_id` with a UUID v4 in `Idempotency-Key`. Both 201 and 200 replay provide authoritative detail. |
| Customer and Mitra detail, `repair_detail_page.dart` | `GET /api/v1/repairs/{id}/`. Refresh is available from the app bar and pull gesture. |
| Pending edit, `repair_form_page.dart` | `PATCH /api/v1/repairs/{id}/` sends changed item name and description only. |
| Pending cancellation, `repair_detail_page.dart` | `POST /api/v1/repairs/{id}/cancel/` sends an empty JSON object after confirmation. |
| Mitra decision, `repair_detail_page.dart` | `POST /api/v1/repairs/{id}/transition/` sends the last read `expected_status`, the chosen `target_status`, and the reason when entered. The client displays recognized server actions only. |

## Models and data handling

`lib/models/repair.dart` has `RepairRequest`, `RepairDetail`, `RepairHistoryEntry`, typed action/status keys and `RegisteredRepairPartner`. Optional timestamps, descriptions and history have explicit presentation fallbacks. Unknown status keys remain in the model and render with the shared fallback badge. Malformed required fields fail the load. `BenerinApi` preserves the original repair-list accessor and exposes typed Module B methods with field feedback, a conflict message and sign-in detection. Its cookie jar, CSRF header and same-origin Referer remain shared.

Only names and descriptions are editable after submission. Item names are limited to 150 Unicode code points and reasons to 2,000, after trimming. Description has no API field-length limit. The existing web rule permits requesting service from an active registered Mitra whose listed categories do not include the selected item. The app explains the mismatch without creating a second partner search.

The submission form keeps its input across steps and recoverable errors. A single UUID is generated for an attempt and reused after an ambiguous response. The form reloads the list and preserves the submitted body before allowing the same request to be sent again. There is no automatic mutation retry. The key and draft are held while the form is open. After closing an ambiguous draft or restarting the app, check the list before starting another one.

## Tracking, state and ownership

Repair history displays the newest recorded event first, with the API's deterministic ordering retained in reverse. The stage legend highlights the authoritative current status and marks only recorded stages. Rejected, cancelled and unable-to-repair outcomes use their own status presentation. Terminal details provide no mutation controls.

The shell invalidates the shared repair list on confirmed saves and conflicts. A successful manual detail reload also refreshes Beranda and the repair list. A refresh reloads the selected status filter from its first page. Results from a previous filter or session are discarded. The client keeps existing rows on a failed continuation and offers a retry for the same cursor. It clears protected state when the account changes. If the API reports an expired session, the existing Akun form can renew it. An unchanged account ID and role retain the current draft. Switching accounts closes the protected routes. A 409 reloads the current detail and available controls. An unavailable or unauthorized detail shows a recoverable state with back navigation.

Discovery and partner profile keep ownership of their existing screens. Only a validated registered partner detail enters the Module B form. External map IDs and legacy profile IDs cannot be used for this handoff. Module E's existing Impact endpoint counts completed repairs. Its existing pending-review endpoint reports eligible repair IDs. Module B offers no review button until Module E provides a supported Flutter entry point.

## Soft Editorial components

`lib/widgets/repair_editorial.dart` provides a contextual forest header, a content-sized overlapping surface, a bottom action bar and local timestamp formatting. `RepairSummaryCard` keeps the shared category art and status badge with a full-card tap target. `RepairDetailPage` supplies the state card and timeline. `ModulePage`, `ApiPanel`, `ModuleState` and the original theme remain in use.

M6.1 adds a subtle contour to the contextual header and brings the assigned Mitra directly below the status surface. At larger text scales the header uses the existing section-heading style with normal system scaling, giving the status more room below a long item name. History keeps the actual event, actor, time and supplied reason, with actor and time on a wrapping metadata line. Request rows group the badge with the date. The Mitra overview emphasizes incoming decisions and uses the assigned account totals supplied by the API. If the backend returns the legacy response, the screens display the original 50-record limit.

The submission form keeps labels visible while editing, marks the chosen category in the native menu, and identifies the receiving Mitra in both steps. After a failed validation, corrected fields clear their inline error as the user edits them. The confirmation presents the recipient before the item and damage summary. At larger text scales, compact app-bar titles leave room for back navigation. The safe-area action bar, screen scroll and native confirmation dialogs continue to handle keyboard and large-text layouts.

The submission receipt uses a full Forest surface, a centered checkmark on white, and a Moss Mist action to open the real repair detail. The receipt keeps the server status visible and supports scrolling at larger text sizes. The paper surface below the Forest tracking header has rounded upper corners at the overlap.

## Local verification and demo

1. Start the M3 Django branch with an isolated test database and synthetic accounts. Confirm an active registered Mitra is present. Use a local URL as the compile-time `API_BASE_URL`. For an emulator with a forwarded host port, run `adb -s <serial> reverse tcp:8126 tcp:8126` and build with `flutter build apk --debug --dart-define=API_BASE_URL=http://127.0.0.1:8126`. The default remains the existing PWS URL.
2. Run `flutter analyze` and `flutter test`. Transport tests exercise actual HTTP request construction against an in-process server. Widget scenarios use injected fixtures. Neither changes production records.
3. Demo login, discover the registered partner, submit, update the pending description, and switch to an assigned Mitra. Accept, start and complete the same repair. Reopen it as the Customer and compare the status, history and Impact with the same Django record. Use distinct synthetic requests for cancellation and the two unsuccessful outcomes.

## PAS individual evidence

| Requirement | Representative implementation |
| --- | --- |
| DRF serializer and view | Django `mobile_api/repair_serializers.py` and `mobile_api/repair_views.py` in M3 |
| Flutter layout | `lib/pages/repair_detail_page.dart` and `lib/widgets/repair_editorial.dart` |
| Flutter input | `lib/pages/repair_form_page.dart` fields and Mitra reason form in `repair_detail_page.dart` |
| Event handling | `_submit`, `_edit`, `_decide`, confirmation and refresh callbacks |
| Asynchronous web service | `repairSummaries`, `repairDetail`, `createRepair`, `editRepair`, `cancelRepair`, `transitionRepair` in `lib/data/benerin_api.dart` |
| JSON processing and rendering | `lib/models/repair.dart` and the dynamic overview, badges and timeline |
| Overall app integration | `lib/navigation/module_navigation.dart` and the Beranda and registered partner handoffs |
| Shared web/mobile records | M3 model and web contract with the same repair ID, actual status and history. The M4 verification report records the local environment and observed results. |

PWS deployment and live verification are separate. The local APK does not make the production endpoint ready for M4; the production backend must include M3 first.
