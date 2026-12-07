# bener.in mobile experience

**Product direction.** Repair before replace. A brand-led Beranda explains the purpose and offers a direct path to discovery or current work. A solid Forest hero and a foreground repair emblem introduce the page. White cards, Space Grotesk and smaller areas of Moss Light carry the rest of the experience. The four category illustrations carry over from M1.

## What we adopted

- Urban Company demonstrates service-first categories and access to providers. Beranda uses the four existing illustrations to show service breadth, with one action to the real discovery list. [Urban Company](https://www.urbancompany.com/app)
- Back Market ties a circular-economy proposition to a tangible next step. bener.in applies that approach with its own “Barang rusak? Benerin dulu.” message and compact repair hero. [Back Market](https://www.backmarket.com/en-us)
- Gojek gives existing transactions a distinct place. Reparasi and Permintaan remain separate from Jelajahi, with a short activity preview on Beranda. [Gojek order help](https://www.gojek.com/id-id/help/gobox/tidak-bisa-melihat-pesanan-yang-berlangsung)
- Sejasa informs Indonesian service terminology, iFixit reinforces recognizable item categories, and Google Maps informs the handoff from a location result to contextual detail. [Sejasa](https://www.sejasa.com/) · [iFixit devices](https://www.ifixit.com/Device) · [Google Maps nearby places](https://support.google.com/maps/answer/4610185)

## Role and screen patterns

| User | Destinations | Beranda |
| --- | --- | --- |
| Guest | Beranda, Jelajahi, Reparasi, Impact, Akun | Repair-first hero, informational categories and a sign-in action for tracking. Reparasi and Impact show sign-in gates. |
| Customer | Beranda, Jelajahi, Reparasi, Impact, Akun | Account-name greeting and up to two repairs from the authorized list. Active rows come first, with recent returned rows as fallback. The list action opens Reparasi. |
| Mitra Reparasi | Beranda, Permintaan, Jelajahi, Akun | Task-oriented hero and up to two assigned requests. Pending rows come first, followed by other active rows. Includes links to Akun and Jelajahi. |

Akun retains the session and form behavior, with separate signed-in identity and login layouts. Jelajahi shows the existing fixed Depok search context, address, service categories and distance when supplied. Profil Mitra separates identity, services, address and authorized contact. Reparasi and Permintaan group the existing returned records without presenting a total or unsupported actions. Impact presents the API count, progress and badge names.

`ModulePage` provides the scrolling content area. A page can supply its own header composition by omitting the default title and description. `ApiPanel.fromFuture` lets Beranda and the full repair list share one session-scoped result and retry operation. Use `RepairSummaryCard` and `RepairStatusBadge` wherever those same read-only repair data appear. Use the current tokens in the [design system](design-system.md).

## Handoffs and ownership

- The shell retains visited destinations within a session and uses a single `BenerinApi`. An auth transition resets the retained views and cached repair response. A protected guest route can return to its intended destination after login when the role has access.
- Jelajahi passes the registered `MitraReparasi` ID from its existing API result into a pushed detail route. Back returns to the same list. Keep external OpenStreetMap IDs separate if discovery adds that source.
- **Hisyam (A)** owns auth and profile behavior. **Hafizh (C)** owns the partner profile; use the contextual route for existing registered results. **Dave (D)** owns actual map, filters, location and saved places. Category tiles on Beranda are informational until a filter handoff exists.
- **Aufa (E)** owns the Review and Impact screens. The shell opens the existing Impact page for Customers. The page reads the completed-repair count from `GET /api/v1/impact/`.
- **Akmal (B)** owns the repair workflow. Beranda and the role-specific list open the same repair detail. Registered partner details hand off Customer submissions, and the server determines available decisions and edits. See [Module B Mobile](module-b-mobile.md) for the data contract and demo.
