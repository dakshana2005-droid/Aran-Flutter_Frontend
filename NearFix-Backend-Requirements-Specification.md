# NearFix – Backend Requirements Specification

**Project:** Team Olympus – NearFix  
**Prepared:** 26 November 2026  
**Audience:** ASP.NET Core Web API / C# backend developer  
**Planned persistence:** Entity Framework Core, Npgsql, PostgreSQL hosted on Supabase  
**Document status:** Source-derived requirements and proposed contracts; not a description of an implemented backend.

## 1. Repository and branch information

| Item | Verified result |
|---|---|
| Repository folder | `D:\Uni com\Final-Project\Project's\Aran-Flutter_Frontend` |
| Requested branch label | “NearFix Dev 2” |
| Exact locally available target | `refs/remotes/origin/feature/nearfix-ui-dev2` |
| Analyzed commit | `0351c1f834202f71e721bc58352c78eac2984bec` |
| Commit subject | `Merge remote-tracking branch 'origin/develop' into feature/nearfix-ui-dev2` |
| Commit author timestamp | `2026-11-25T13:49:15+05:30` |
| Checkout during analysis | `main`, commit `8eb893dee4857c62f8a7a85038713c2335f68aa7` |
| Initial working tree | Clean (`git status --short` returned no entries) |
| Analysis method | Read target objects with Git; extract committed `lib`, `test`, README and pubspec into a temporary directory for source inspection. No checkout, fetch, reset, code edits, dependency installation, migrations, commit, push or merge. |
| Remote freshness | This is the locally available remote-tracking commit; remote HEAD freshness was not verified by fetching. |
| Backend availability | No C# or `.csproj` files found in the target tree. Existing backend implementation, deployed APIs and database schema cannot be verified. |
| Verification performed | Static source, navigation, model, handler, storage and test-source inspection. Flutter/backend tests were **not executed**. |

The only deliverable added to the working directory is this Markdown report. Source evidence below refers to the **target commit**, not the current `main` checkout. Paths are repository-relative and line numbers are one-based. Never interpret mock personal details as real customer records or import demo records into production.

### Evidence register

The short references in this document expand to these exact paths. `B:222` means line 222 of the file identified by B. Additional file paths are provided directly where needed.

| Ref | Flutter source path | Relevant evidence |
|---|---|---|
| ROUTE | `lib/app/routes/app_router.dart` | 25–36 default customer home; 39–299 discovery/booking entry; 303–490 booking/chat/payment/completion routes |
| MAIN | `lib/main.dart` | 9–17 NearFix default entry; alternative RescueLink entry excluded |
| PREVIEW | `lib/nearfix_provider_preview.dart` | 6–11 separate provider entry; 43 dashboard |
| BM | `lib/modules/nearfix/bookings/models/booking_model.dart` | 2–8 statuses; 12–84 fields/defaults; 204–294 serialization |
| BD | `lib/modules/nearfix/bookings/models/booking_draft.dart` | 3–19 customer submission fields |
| B | `lib/modules/nearfix/bookings/repositories/booking_repository.dart` | 36–213 seed/load; 222–265 create; 289–327 update/cancel; 329–425 schedule/start/finish; 428–486 accept |
| BC | `lib/modules/nearfix/bookings/screens/booking_confirmation_screen.dart` | 81–129 coverage/estimate; 898–943 submit and duplicate-tap guard |
| BS | `lib/modules/nearfix/bookings/screens/booking_summary_screen.dart` | 44–73 fallback; 108–119 progress; 148–185 details/chat/payment choices |
| MB | `lib/modules/nearfix/bookings/screens/my_bookings_screen.dart` | 65–116 customer tab predicates; 423–433 placeholder navigation |
| NR | `lib/modules/nearfix/bookings/screens/new_requests_screen.dart` | 10–30 request fields; 125–180 cancellation/local stores; 298–440 accept/decline list effects |
| RD | `lib/modules/nearfix/bookings/screens/request_details_screen.dart` | 60–83 accept; 273 onward decline dialog |
| JD | `lib/modules/nearfix/bookings/screens/job_details_screen.dart` | 65–71 Done navigation; 74–122 status/privacy gates; 125–199 maps/contact; 343–348 dialer |
| SC | `lib/modules/nearfix/bookings/screens/service_completion_screen.dart` | 35 notes input; 85–109 eligibility/payment heuristic; 149–188 simulated completion |
| PM | `lib/modules/nearfix/providers/models/provider_model.dart` | 5–12 service presentation; 16–55 provider fields |
| PR | `lib/modules/nearfix/providers/repositories/provider_repository.dart` | static provider/review fixtures; 1148–1164 synthesized unknown provider; 1416 onward estimates; 1668–1713 fallback pricing |
| TP | `lib/modules/nearfix/service_discovery/screens/top_professionals_screen.dart` | 8–48 list model; 74 onward fixtures; 223–236 filter/sort |
| LOC | `lib/modules/nearfix/service_discovery/screens/set_location_screen.dart` | 64–81 manual text; 91–156 permission check then simulated Colombo location |
| PP | `lib/modules/nearfix/providers/screens/provider_profile_screen.dart` | 73 share; 280 call; 343 service selection/custom request; 383 reviews; 387 service areas |
| SD | `lib/modules/nearfix/providers/screens/service_details_screen.dart` | 45–60 service initialization; 125–163 booking navigation |
| TF | `lib/modules/nearfix/providers/models/transport_fee_model.dart` | 4–12 fee modes; 16–46 fields/formula |
| TR | `lib/modules/nearfix/providers/repositories/transport_fee_repository.dart` | 14 simulated flag; 17–51 in-memory provider-keyed settings |
| Q | `lib/modules/nearfix/quotations/models/demo_quote.dart` | 2–12 item fields; 31–64 draft/totals; 68–84 memory store |
| PQ | `lib/modules/nearfix/quotations/screens/prepare_quote_screen.dart` | 149–179 amount validation; 387–470 send/store/navigate |
| OP | `lib/modules/nearfix/payments/screens/online_payment_screen.dart` | 106–110 eligibility/amount; 127–171 simulated payment; 380 simulation notice |
| BILL | `lib/modules/nearfix/payments/screens/cash_on_delivery_bill_screen.dart` | 45–56 saves on opening; 99–108 eligibility/payment heuristic; 215 simulated download |
| EM | `lib/modules/nearfix/earnings/models/earnings_models.dart` | 5–24 independent payment/settlement enums; 35–71 financial record; 107–141 computed totals |
| ES | `lib/modules/nearfix/earnings/services/demo_earnings_store.dart` | 18–94 independent fixtures; 109–163 aggregates; 211–252 date filters; 265–373 payments/settlements |
| CC | `lib/modules/nearfix/earnings/services/olympus_commission_calculator.dart` | 51–71 policy/tiers; 76 onward progressive calculation |
| EP | `lib/modules/nearfix/home/screens/edit_provider_profile_screen.dart` | 14–41 memory profile; 127–149 unsupported camera/mobile gallery; 173–189 save |
| MS | `lib/modules/nearfix/home/screens/my_services_screen.dart` | 14–35 services/experience/bio store; 223–290 save/fee validation; 779 bio limit |
| SA | `lib/modules/nearfix/home/screens/service_area_screen.dart` | 10–35 radius/areas; 321–348 save; 577–578 1–30 km slider |
| AV | `lib/modules/nearfix/home/screens/availability_screen.dart` | 10–41 weekdays/hours/vacation/pause; 229–264 validation/save |
| NOT | `lib/modules/nearfix/home/screens/notifications_screen.dart` | 10–24 notification fields; 68–152 local read state/fixtures; 159–168 chat navigation |
| CHAT | `lib/modules/nearfix/home/screens/demo_chat_screen.dart` | 35–62 seeded conversation and local provider reply |
| CCHAT | `lib/modules/nearfix/bookings/screens/customer_booking_chat_screen.dart` | 104–159 customer-local messages; 187–197 simulated call; 668 simulated attachment |
| REV | `lib/modules/nearfix/home/models/demo_review.dart` | 2–14 provider review fields; 58 current provider; 63–103 aggregates/add helper |
| RR | `lib/modules/nearfix/home/screens/ratings_reviews_screen.dart` | 9–14 sorts; 36–99 filtering and local five-item pagination |
| CR | `lib/modules/nearfix/feedback/models/customer_review.dart` | 15–23 public review fields |
| STORE | `lib/core/storage/local_booking_storage.dart` | 10 demo storage key; 13–31 JSON persistence |

## 2. Existing Flutter functionality summary

### Navigation and reachability

**Customer, normal application entry:** MAIN → ROUTE → NearfixHomeScreen → ChooseServiceScreen or category-specific SetLocationScreen → TopProfessionalsScreen → customer-facing ProviderProfileScreen → ServiceDetailsScreen → BookingConfirmationScreen → BookingSummaryScreen. From summary: booking-specific chat, payment choice, OnlinePaymentScreen, bill and ServiceCompletionScreen. MyBookingsScreen groups records and opens their details; cancellation details has a dedicated route. Public provider reviews are reachable from the customer provider profile. The provider profile under `providers/screens` is distinct from the provider's own profile under `home/screens`.

**Provider, separate preview entry:** PREVIEW → ProviderDashboardScreen → NewRequestsScreen → RequestDetailsScreen → JobDetailsScreen. Dashboard/profile navigation reaches provider jobs, schedule/upcoming/history, upcoming today, earnings and its four financial lists/details, ratings/reviews, notifications → DemoChatScreen, own profile → edit profile/services/transport/service area/availability/account settings → password/phone/notification/language settings. Entry into this provider experience from the normal customer router is not implemented. See `home/screens/provider_dashboard_screen.dart:40–199` and `home/screens/provider_profile_screen.dart:63–205`.

**Implemented but disconnected:** PrepareQuoteScreen contains working local item editing and send logic; it can open QuoteDetailsScreen. No construction of PrepareQuoteScreen or route into it was found elsewhere in `lib`. Thus quotation editing is not a verified reachable user journey. `BookingRepository.startJob`, `completeJob`, and `DemoReviewsStore.addCustomerReview` have definitions but no callers elsewhere in `lib`. JobDetails “Done” navigates home; it does not finish work (JD:65). Do not infer working job-start, provider-finish or customer-review submission controls from helper names.

### State and integration

The branch contains 78 NearFix Dart files, including presentation widgets, models, repositories and screens. The main app wraps Riverpod ProviderScope, but the inspected NearFix flows primarily use StatefulWidget/setState, static stores, ValueNotifier/AnimatedBuilder and Navigator/GoRouter. Booking records survive web reload through browser localStorage; the non-web implementation is only an in-memory map (`lib/core/storage/web_storage_stub.dart:1–15`). Other provider settings, quotes, notifications, replies and earnings are session-local stores. They are not a coherent authenticated database.

`lib/core/network/api_client.dart:1`, `security/auth_session_service.dart:1`, `security/role_permission_service.dart:1`, `storage/secure_storage_service.dart:1`, `notifications/notification_service.dart:1`, `utils/validators.dart:1`, and `lib/app/config/app_config.dart:1` are TODOs. Supabase hosting does not establish that Supabase Auth, Storage or Realtime has been selected. These are architecture decisions, not existing integrations.

## 3. Functionality-to-backend requirements mapping

### Classification and priority

- **I:** Implemented in Flutter – Backend Required.
- **P:** Partially Implemented in Flutter – Backend Requirements Need Clarification.
- **M:** Mock or Simulated Functionality – Backend Required.
- **F:** Frontend-Only Functionality – Backend Not Required.
- **S:** Skipped or Placeholder Functionality – Confirmation Required.
- **P0:** foundation/security; **P1:** core commercial journey; **P2:** supporting persisted features; **C:** conditional, not mandatory until confirmed.

An M classification does not authorize replacing a clearly labeled demo with live money movement without deciding the payment/settlement design. API IDs refer to **proposals** in section 4. Evidence aliases expand in section 1. Tables are proposed, not discovered.

### Consolidated mapping

| ID | Module | Flutter Functionality | Flutter File | Current Behavior | Required Backend Work | Proposed API | Database Tables | Priority |
|---|---|---|---|---|---|---|---|---|
| F01 | Identity | Sessions, role protection | core security TODOs; MAIN:16 | P: no login/session implementation | Establish identity issuer and ownership policies before private data | A01–A03 conditional contract | users; identity-provider storage | P0 |
| F02 | Discovery | Choose category/services | `service_discovery/screens/choose_service_screen.dart:7–115`; PR | M: bundled category/provider service data | Stable catalog IDs and valid provider offerings; UI selection stays local | A04, A07 | categories, services, provider_services | P1 |
| F03 | Discovery | Enter service location | LOC:64–156 | P: manual text; GPS always becomes demo Colombo | Validate submitted location; resolve coverage/distance strategy; device permission remains frontend | A05/A09 consume location | providers, bookings | P1 |
| F04 | Discovery | Top professionals/filter/map | TP:74–236 | M: fixed distances/availability and painted maps | Provider listing, actual coverage, rating/availability projections | A05 | providers, provider_services, availability, reviews | P1 |
| F05 | Providers | Public profile/service area/reviews | PM:16–55; PP:343–387; CR | M: fixture profile and reviews | Public projection; verified fields server-owned; scope public phone policy | A06, A08 | providers, provider_areas, reviews | P1 |
| F06 | Estimates | Service estimate/custom request | SD:45–60,125; BC:108–129; PR:1668 | M: hardcoded labor and distance ×150 travel; “Others” text | Calculate authoritative indicative cost; custom labor can require quotation | A09 | provider_services, transport_settings | P1 |
| F07 | Booking | Edit draft/provider/location/date/time; submit | BD:3–19; BC:898–943 | M: draft local, random NF ID, 350 ms delay | Transactional booking, eligibility and duplicate protection | A10 | bookings, booking_services, booking_events | P1 |
| F08 | Booking | Summary/tracking/customer tabs | BS:44–119; MB:65–116 | M: local records, fallback records and status-derived progress | Owner-scoped reads, stable statuses and counts | A11, A12 | bookings, booking_events | P1 |
| F09 | Booking | Customer cancel/cancellation details | B:303–327; `bookings/screens/cancellation_details_screen.dart:36–44` | M: local cancel except completed/cancelled; read-only details/refund label | Atomic state validation, actor/time/reason, truthful payment/refund projection | A13, A12 | bookings, booking_events, payments | P1 |
| F10 | Provider requests | List, accept, decline/cancel request | NR:151–180,298–440; RD:60–83 | M: separate fixture inbox and local accepted/declined sets | Derive inbox from directed customer bookings; atomic decision and audit | A11, A14, A15 | bookings, booking_events | P1 |
| F11 | Provider jobs | Active list, calendar, upcoming today/history/search | B:337–389; `home/screens/provider_jobs_screen.dart:113`; `provider_schedule_jobs_screen.dart:147–210`; `upcoming_today_screen.dart:76` | M: all local bookings; no real provider isolation | Provider-scoped scheduling and aggregate reads; date/search filters | A11, A16 | bookings | P1 |
| F12 | Provider jobs | Customer address/contact/directions | JD:74–199,343–348 | P: local flags gate sensitive data; Maps/tel launch | Omit unauthorized contact/location in server response; role/status checks | A12 | bookings, users, providers | P1 |
| F13 | Quotations | Prepare itemized quote/send/details | Q:2–84; PQ:149–179,387–470 | P: disconnected screens; memory draft sent as awaiting approval | Conditional versioned quote persistence and approval workflow | A17–A19 | quotes, quote_items | C/P1 |
| F14 | Job lifecycle | Start/finish work | B:393–425; JD:65 | P: repository helpers uncalled; Done is navigation | Decide trigger/actor; enforce lifecycle if enabled | A20, A21 | bookings, booking_events | C/P1 |
| F15 | Completion | Customer confirm completion/notes | SC:35,107–109,149–188 | M: delay and local completion; notes not saved | Persist acknowledgment, validate finished work/approved quote, keep payment independent | A22 | bookings, booking_events | P1 |
| F16 | Payments | Choose method/card/wallet demo payment | BS:180 onward; OP:106–171 | M: local method and paid flag; no real charge | Persist method, authoritative payment record; gateway choice conditional | A23–A25 | payments, bookings, invoices | P1 |
| F17 | Billing | Save/reopen bill | BILL:45–56,99–108 | M: bill reference saved on screen opening | Immutable bill snapshot and unique reference, truthful payment state | A26 | invoices, invoice_items, payments | P1 |
| F18 | Earnings | Summary/history/completed-paid/pending/detail | EM:35–141; ES:109–163,211–252; `earnings/screens/earning_screen.dart:39–94` | M: unrelated fixture ledger, local date filters | Derive from same bookings/invoices/payments; per-provider totals | A27, A28 | bookings, invoices, payments, commission_assessments | P1 |
| F19 | Cash/payment reconciliation | Record customer payment | ES:265–294; `earnings/screens/pending_payments_screen.dart:562–563`; `payment_details_screen.dart:310–311` | M: full amount marked paid locally | Controlled cash confirmation; online payment cannot be asserted by provider | A29 | payments, booking_events | P1 |
| F20 | Commission | Calculate due, outstanding, collected, settlement | CC:51–107; ES:299–373; `earnings/screens/commission_outstanding_screen.dart:609–624` | M: correct progressive calculator; settlement instantly counted | Assess only eligible completed/paid job; reconcile collections independently | A30–A32 | commission_assessments, commission_settlements, settlement_allocations | P1 |
| F21 | Profile | View/edit name/bio/avatar/remove photo | EP:14–41,127–189; `home/screens/provider_profile_screen.dart:139` | M: Rahul fixture and memory image bytes; web picker | Persist owner profile and safe avatar reference; never accept verification flag | A33–A36 | providers | P2 |
| F22 | Provider services | Services/experience/bio/transport fees | MS:14–35,223–290; TF/TR | M: session stores; separate pricing sources | Valid offerings/settings with shared pricing calculation | A37–A40 | provider_services, providers, transport_settings | P1 |
| F23 | Coverage/availability | Areas/radius, days/hours/vacation/emergency pause | SA:10–35,321–348; AV:10–41,229–264 | M: independent local settings | Persist, validate and consume consistently in discovery/booking | A41–A44 | provider_areas, providers, availability | P1 |
| F24 | Messaging | Customer booking chat/provider reply | CCHAT:104–159; CHAT:35–62 | M: separate local histories; provider seeded from notification | Shared authorized conversation and durable ordered messages | A45–A47 | conversations, messages | P2 |
| F25 | Notifications | Inbox/read state/job-message preferences | NOT:10–168; `home/screens/notification_preferences_screen.dart:7–24,60–65` | M: fixed inbox, read set, two booleans | Recipient-owned inbox/read state/preferences; event-driven creation | A48–A51 | notifications, notification_preferences | P2 |
| F26 | Reviews | Customer display/provider ratings/filter/sort/load more | CR; REV:63–103; RR:36–99; `feedback/screens/customer_reviews_screen.dart:25–32` | M: two fixture datasets | Consistent review projection and provider aggregates | A08 | reviews, bookings | P2 |
| F27 | Account security | Change password/phone/logout | `home/screens/change_password_screen.dart:54–119`; `update_phone_number_screen.dart:82–118`; `account_settings_screen.dart:184–201` | P: validation and preview notices only | Conditional identity-backed operations, no fake success | A02, A03, A52–A54 | identity storage/users | C/P0 |
| F28 | Local UX | Language/navigation/pickers/maps/dialer/formatting | JD:125–166,343; `home/screens/language_settings_screen.dart:56`; widgets | F: local UI behavior | No dedicated backend operations | None | None | Frontend |
| F29 | Unfinished actions | Global chat/profile, home search/filter/menu/bell/location chip, review write, attachments, download | `home/screens/nearfix_home_screen.dart:102–145,318–322`; CCHAT:668; BILL:215; REV:96 | S: notices, uncalled helper or simulated download | Confirm scope; do not include mandatory APIs just for placeholders | None mandatory | None mandatory | C |

### Inputs, outputs, validations and dependencies

These requirements complement the consolidated table; every ID inherits its cited source evidence. Backend-required rows use section 4 contracts. All new limits below are **proposed backend constraints**, not claims about existing Flutter validation.

| Requirement | Role and input → output | Rules and dependencies |
|---|---|---|
| F01/F27 | Authenticated customer/provider; credentials or identity session → trusted subject/roles; password/current/new, new phone → verified change result | Identity design must precede private APIs. No role selection from request body. Password screen checks ≥8 characters, letter, digit, special character, difference and matching confirmation; server must verify current password. Phone screen normalizes Sri Lankan format and rejects current number; verification mechanism is absent. |
| F02–F05 | Customer/browse user; category, location, filter, provider ID → catalog, provider list/details/reviews | Within-5-km filter is ≤5; top-rated is descending rating; available-now is a boolean fixture today. Replace distances/availability with shared policy, not client flags. Unknown provider must return 404, not generated profile. Depends on F21–F23 and F26. |
| F06 | Customer; provider, selected services and optional other description/location → labor/travel estimate and pricing certainty | Sum selected labor once per service and one transport fee per visit (BC:108–129). Custom description cannot silently establish final labor price. Depends on catalog, coverage and transport settings. |
| F07 | Customer; BD fields plus proposed precise address/slot boundaries → pending booking | At least one valid service or nonblank other request. Validate provider offering, coverage, availability, future slot and identity. Generate IDs/time/price server-side. Submission currently checks only service/custom selection; deeper backend checks are additions. |
| F08–F12 | Customer owner/assigned provider; ID or scoped list filters → booking, status/counters, permitted contact/location | Customer pending includes pending-confirmation and confirmed-but-unfinished; active is in-progress. Provider active includes confirmed and in-progress. Today uses Asia/Colombo. Provider upcoming code also includes pending-confirmation despite its “confirmed” comment. Do not unify these tabs blindly. Cancel/decline require allowed state and audit. |
| F13 | Assigned provider; item category/description/amount → saved version and total; customer decision → approved/rejected quote | Proposed workflow pending confirmation. UI permits blank amount/zero despite send error saying “positive”; determine zero-price policy. Server sum, typed categories, immutable approved version; depends on booking. |
| F14/F15 | Assigned provider reports start/finish if enabled; customer confirms with optional notes → lifecycle/acknowledgment | Provider trigger absent. Customer confirmation exists but must not make payment paid. Reject premature/unauthorized transitions and duplicate event side effects. Depends on quote decision and work-finish evidence. |
| F16/F17/F19 | Customer method selection/payment session; authorized cash receipt → payment and bill | Approved quote + finished work is current UI gate. Use authoritative amount; no card/CVV/wallet credentials in NearFix DTO/storage. Persist invoice independently of payment. Cash confirmation authority and cancellation refunds need decisions. |
| F18/F20 | Provider; date filter/job ID, settlement amount/method → financial records, commission due/collected/outstanding | Completed AND paid AND commercial only. No client labor totals or provider assertion of reconciled commission. Settlement >0 and ≤outstanding; partial allocations valid. Depends on immutable invoice and payment evidence. |
| F21 | Provider owner; nonblank name, bio, image/removal → updated public/own profile | Profile name required; bio limit proposed 500 to match MS bio field. Allowlisted safe image data; verification read-only. Camera/mobile gallery unfinished; web image selection exists. |
| F22 | Provider owner; service IDs, experience band, bio; free/fixed/distance fee inputs → validated settings | ≥1 service; nonnegative finite money, known experience band, maximum lengths; free=0, fixed=fixedFee, distance=baseFee+distance×chargePerKm. Values must affect A09 and new bookings, not old quotes. |
| F23 | Provider owner; unique areas, radius 1–30 km; weekdays 1–7, hours, vacation dates/pause → settings | ≥1 area/day; end later than start; vacation dates both present or both absent, end≥start. Confirm radius center, area-vs-radius semantics and vacation without dates. Existing bookings should not be silently cancelled when settings change. |
| F24 | Booking participants; conversation ID/text → message with trusted sender/time | Nonblank trimmed text; proposed 4,000 characters; only parties can read/write. Client-generated idempotency key prevents duplicates. Decide conversation initiation before booking; provider demo conversation has no booking link. No attachment mandate. |
| F25 | Recipient; read marker/preferences → inbox/unread count/preferences | Only jobUpdates/messages toggles exist; no promotions. Persist recipient ownership; create notifications after committed commercial events. Push/device-token delivery is not implemented and remains conditional. |
| F26 | Browse user/provider; provider ID, stars, sort, page → reviews plus rating/count/distribution | Star filters 1–5; sorts mostRecent/oldestFirst/highestRating/lowestRating. Stable tie-break by ID/date. Verified-customer badge must derive from actual completed booking. New review submission is not reachable and remains conditional. |

## 4. Required REST API endpoints

**Every endpoint in this section is a proposed backend requirement. None is verified as implemented.** Routes use `/api/v1/nearfix` unless shown under `/api/v1/auth`. An ID denotes one method/route contract. Conditional endpoints are marked **C**; they do not become mandatory simply because this document supplies a design.

### Shared contract rules

- Roles: **U** = signed-in customer or provider; **Cst** = customer owner; **Prv** = provider owner/assigned provider; **Pub?** = public browsing proposed, visibility decision pending; **Svc** = verified trusted integration/reconciliation process, not a mobile role.
- All path IDs are opaque server IDs. JSON examples use readable demo-style IDs to match Flutter vocabulary, not an ID-generation prescription. Database UUIDs may serialize as strings; keep `reference` separately for NF/INV display identifiers.
- List requests accept `cursor` and `limit` (default 20, proposed maximum 100); responses use `{items:[],nextCursor:null}`. Stable sort required. GET has no request body; parameters not listed are absent. Commands use JSON unless explicitly multipart.
- Every protected endpoint checks JWT and record scope: 401 invalid/missing token, 403 forbidden function, 404 missing or concealed foreign record. Every input-bearing endpoint uses 400 validation error. 409 means stale version, invalid state, duplicate conflicting action or booking conflict. Rate-limited endpoints may return 429. Uploads also use 413/415. Transient downstream failure uses 503. These shared codes apply to **each relevant row** below in addition to its success code.
- Mutating commands on existing records require `If-Match` opaque version/ETag; mismatched precondition returns 412. Booking, quote-send, payment, completion, message and settlement creation require `Idempotency-Key`; replay with same payload returns original outcome, reuse with different payload returns 409. Version/idempotency fields are backend additions.
- Errors use `{type,title,status,code,detail,errors,traceId}`; `errors` maps field names to lists. No stack traces, tokens or personal data in error detail. Example: `{"type":"about:blank","title":"Booking conflict","status":409,"code":"slot_unavailable","detail":"Choose another slot.","errors":{},"traceId":"request-trace"}`.
- DTO names refer to section 5. Section 3 ID is the endpoint's screen/evidence/dependency mapping. Business rules in section 7 apply in addition to row validations.

### Identity foundation — conditional issuer contract

The app lacks login/register UI. Authentication is a required security dependency; these exact session routes are **conditional on choosing application-managed identity**. If an external issuer handles sessions, use its SDK/contracts and do not duplicate token issuance. Supabase database hosting alone does not choose the issuer. Registration, reset-password and onboarding flows are not specified by this UI.

| ID / API | Method / route | Roles; parameters/body → response | Validation/business; success; screen/dependency |
|---|---|---|---|
| A01 C Create session | POST `/api/v1/auth/sessions` | anonymous; `{identifier,password}` → SessionDto | Verify credentials and account state, throttle, generic failure; 200; F01, issuer decision |
| A02 C Refresh session | POST `/api/v1/auth/sessions/refresh` | valid refresh credential; `{refreshToken}` → SessionDto | Rotation/replay detection, revoke compromised family; 200; F01/F27 |
| A03 C Logout session | DELETE `/api/v1/auth/sessions/current` | U; no body → no body | Revoke current refresh session; frontend clears local tokens; 204; F27 |

### Discovery and pricing

| ID / API | Method / route | Roles; parameters/body → response | Validation/business; success; screen/dependency |
|---|---|---|---|
| A04 Catalog | GET `/catalog` | Pub?; no query → CatalogDto | Return active category/service IDs, labels; UI colors/icons stay local; 200; F02 |
| A05 Find providers | GET `/providers` | Pub?; `categoryId,area,latitude?,longitude?,radiusKm?,availableNow?,sort?` + paging → ProviderSummaryDto page | Known category, coordinate pair/ranges; radius filter requires resolved location; sort rating/distance; derive availability; 200; F03/F04 → F22/F23/F26 |
| A06 Provider profile | GET `/providers/{providerId}` | Pub?; path → ProviderDto | Active provider or 404; public projection excludes private base location; 200; F05 |
| A07 Provider offerings | GET `/providers/{providerId}/services` | Pub?; path → ProviderServicesDto | Valid provider, active offerings; 200; F02/F06/F22 |
| A08 Provider reviews | GET `/providers/{providerId}/reviews` | Pub?/Prv for own extended view; `stars?,sort?` + paging → ReviewPageDto | Stars 1–5, supported sorts; completed-booking-derived badges and aggregates; 200; F05/F26 |
| A09 Estimate | POST `/estimates` | Cst; EstimateRequest → EstimateDto | Valid provider/services/location; server pricing, one travel charge, flag custom work unpriced; no reservation; 200; F06 → F22/F23 |

### Bookings and provider operations

| ID / API | Method / route | Roles; parameters/body → response | Validation/business; success; screen/dependency |
|---|---|---|---|
| A10 Submit booking | POST `/bookings` | Cst; BookingCreateDto → BookingDto | Validate selection/slot/coverage, derive owner/estimate, create pending record atomically; 201 + Location; F07 |
| A11 List own bookings/requests/jobs | GET `/bookings` | U; `view=customerPending/customerActive/completed/cancelled/providerRequests/providerActive/schedule/upcoming/history/upcomingToday`, `date?,q?` + paging → BookingPageDto | Role-valid view; scope in database query; Asia/Colombo date boundaries; return counts independently of page; 200; F08/F10/F11 |
| A12 Booking detail | GET `/bookings/{bookingId}` | Cst/assigned Prv; path → BookingDto | Join authoritative quote/payment/invoice; redact contact/address unless entitled; never substitute first fixture; 200; F08/F09/F12 |
| A13 Cancel booking | POST `/bookings/{bookingId}/cancellations` | Cst; `{reason}` → BookingDto | Current frontend permits pre-completion including in-progress; production in-progress policy unresolved. Reject completed/already-cancelled except idempotent replay; write actor/time; 200; F09 |
| A14 Accept request | POST `/bookings/{bookingId}/acceptance` | assigned Prv; `{}` → BookingDto | Pending only; revalidate availability/concurrency; confirm assignment, not quote approval; 200; F10 |
| A15 Decline request | POST `/bookings/{bookingId}/decline` | assigned Prv; `{reasonCode,reason?}` → BookingDto | Pending only, bounded reason and required text for other; persist provider decision. Proposed projection cancelled with provider actor; confirm rerouting policy; 200; F10 |
| A16 Dashboard | GET `/provider/dashboard` | Prv; no body/query → DashboardDto | Own pending requests, active jobs, today items, ratings, net paid labor; compute from shared records; 200; F11/F18/F26 |
| A17 C Send quote | POST `/bookings/{bookingId}/quotes` | assigned Prv; QuoteCreateDto → QuoteDto | Confirmed booking, typed items, finite nonnegative amounts, server total/version; awaiting approval, never auto-approved; 201; F13 |
| A18 C Read quote | GET `/bookings/{bookingId}/quotes/latest` | Cst/assigned Prv; path → QuoteDto | Same booking scope; 404 if no quote; 200; F13 |
| A19 C Decide quote | POST `/bookings/{bookingId}/quotes/{quoteId}/decision` | Cst; `{decision:"approved"\|"rejected"}` → QuoteDto | Only latest awaiting version; immutable approval ties amount to booking, stale/conflicting decision fails; 200; F13; customer decision UI absent |
| A20 C Start job | POST `/bookings/{bookingId}/work-start` | assigned Prv; `{}` → BookingDto | Confirmed, approved quote, no cancellation; start timestamp and inProgress; 200; F14; no UI caller |
| A21 C Report work finished | POST `/bookings/{bookingId}/work-finish` | assigned Prv; `{}` → BookingDto | In-progress + approved quote; set work-finished timestamp independently of customer acknowledgment; 200; F14 |
| A22 Confirm completion | POST `/bookings/{bookingId}/completion-confirmation` | Cst; `{notes?}` → BookingDto | Approved quote + server work-finished record, not cancelled; persist notes/acknowledgment; payment unchanged; 200; F15 → F13/F14 decisions |

### Customer payments, invoices and provider finance

| ID / API | Method / route | Roles; parameters/body → response | Validation/business; success; screen/dependency |
|---|---|---|---|
| A23 Select payment method | PUT `/bookings/{bookingId}/payment-method` | Cst; `{method:"cash"\|"card"\|"wallet"}` → BookingDto | Allowed method; cannot rewrite a settled payment; selection never marks paid; 200; F16 |
| A24 C Begin online payment | POST `/bookings/{bookingId}/payment-sessions` | Cst; `{method:"card"\|"wallet"}` → PaymentSessionDto | Approved invoice + finished work; amount loaded server-side; create/reuse pending session. Gateway/tokenized UI decision required; 201; F16 |
| A25 C Payment callback | POST `/integrations/payments/{gateway}/events` | Svc signed callback; gateway-specific event envelope → `{accepted:true}` | Verify signature/replay/amount/currency/merchant/reference, transactionally record success/failure; acknowledge duplicate once; 200; F16/F19; exact body depends on gateway |
| A26 Booking bill | GET `/bookings/{bookingId}/invoice` | Cst/assigned Prv; path → InvoiceDto | Read existing issued snapshot and actual payment state; GET does not create bill or mark paid; 200; F17 |
| A27 Earnings summary | GET `/provider/earnings/summary` | Prv; `period=all/today/thisWeek/thisMonth` → EarningsSummaryDto | Explicit period boundaries and common ledger; completed/paid rule; 200; F18/F20 |
| A28 Earnings records/detail | GET `/provider/earnings` | Prv; `period?,kind=all/completedPaid/pendingPayment/outstandingCommission,bookingId?` + paging → EarningsRecordDto page | Own commercial jobs only; use bookingId for detail; totals not paginated sums; 200; F18/F19/F20 |
| A29 Record cash receipt | POST `/bookings/{bookingId}/cash-receipts` | assigned Prv subject to chosen confirmation policy; `{receivedAt?,receiptReference?}` → PaymentDto | Completed eligible booking, exact unpaid invoice balance server-derived; no arbitrary amount/online-paid assertion; audit actor; 201; F19 |
| A30 Commission collections | GET `/provider/commission-settlements` | Prv; paging → SettlementDto page | Only own collections/submissions with truthful verification status; 200; F20 |
| A31 Submit settlement | POST `/provider/commission-settlements` | Prv; `{amount,method,receiptReference?}` → SettlementDto | Positive amount ≤own outstanding; bank submission starts pendingVerification, not collected; 201; F20 |
| A32 C Reconcile settlement | POST `/commission-settlements/{settlementId}/reconciliation` | Svc; `{decision:"verified"\|"rejected",externalReference}` → SettlementDto | Trusted reconciliation only; lock eligible assessments, allocate at most outstanding, verify actual collection; 200; F20. No admin UI exists; process/actor must be chosen. |

No production “mark online payment paid” or “simulate settlement” endpoint is required. Demo endpoints, if separately requested, must be test-environment-only and cannot feed production earnings. A25/A32 are necessary integration designs if live collection is approved, not features implemented in Flutter.

### Provider settings, messaging and notifications

| ID / API | Method / route | Roles; parameters/body → response | Validation/business; success; screen/dependency |
|---|---|---|---|
| A33 Own profile | GET `/provider/profile` | Prv; none → OwnProviderDto | Identity-scoped private projection; 200; F21 |
| A34 Edit profile | PATCH `/provider/profile` | Prv; `{name?,bio?,avatarId?}` → OwnProviderDto | Nonblank supplied name, length limits; avatar owned/validated; no verification/role/rating writes; 200; F21 |
| A35 Upload avatar | POST `/provider/profile/avatar` | Prv; multipart `file` → `{avatarId,avatarUrl}` | Proposed ≤5 MiB JPEG/PNG/WebP, inspect signature/decode/dimensions, strip metadata, random object key; attach on save; 201; F21 |
| A36 Remove avatar | DELETE `/provider/profile/avatar` | Prv; none → no body | Own avatar only; detach and safely retire unreferenced object; 204; F21 |
| A37 Own services | GET `/provider/services` | Prv; none → ProviderServicesDto | Include services/experience/bio; 200; F22 |
| A38 Save services | PUT `/provider/services` | Prv; `{serviceIds,experience,bio}` → ProviderServicesDto | ≥1 unique active service, known experience option, bio≤500; retain historical service snapshots; 200; F22 |
| A39 Transport settings | GET `/provider/transport-settings` | Prv; none → TransportSettingsDto | Current provider from identity; 200; F22 |
| A40 Save transport | PUT `/provider/transport-settings` | Prv; TransportSettingsWriteDto → TransportSettingsDto | Known feeType and finite nonnegative amounts; inactive values may be retained but unused; 200; F22 |
| A41 Service areas | GET `/provider/service-areas` | Prv; none → ServiceAreaDto | Own configuration; 200; F23 |
| A42 Save areas | PUT `/provider/service-areas` | Prv; `{radiusKm,areas}` → ServiceAreaDto | 1–30 km and ≥1 trimmed unique area; resolve area identifiers/center policy; 200; F23 |
| A43 Availability | GET `/provider/availability` | Prv; none → AvailabilityDto | Own hours/pauses; 200; F23 |
| A44 Save availability | PUT `/provider/availability` | Prv; AvailabilityDto without version → AvailabilityDto | Days 1–7, nonempty, end>start; paired ordered vacation dates; pause semantics; 200; F23 |
| A45 Booking conversation | GET `/bookings/{bookingId}/conversation` | Cst/assigned Prv; path → ConversationDto | Conversation provisioned with eligible booking, no arbitrary participant selection; 200; F24 |
| A46 Message history | GET `/conversations/{conversationId}/messages` | participants; paging → MessageDto page | Scope every query, ascending server time/ID; 200; F24 |
| A47 Send message | POST `/conversations/{conversationId}/messages` | participants; `{text}` → MessageDto | Trim/nonblank/max length; derive sender/time; persist then notify recipient; 201; F24 |
| A48 Inbox | GET `/notifications` | U; `unreadOnly?` + paging → NotificationPageDto | Recipient-filtered; return unread count; 200; F25 (provider UI currently reachable) |
| A49 Read notification | PUT `/notifications/{notificationId}/read` | recipient; `{}` → NotificationDto | Idempotently set readAt; 200; F25 |
| A50 Preferences | GET `/notification-preferences` | U; none → NotificationPreferencesDto | Own two persisted toggles; 200; F25 |
| A51 Save preferences | PUT `/notification-preferences` | U; `{jobUpdates,messages}` → NotificationPreferencesDto | Booleans only, no promotional toggle; 200; F25 |
| A52 C Change password | PUT `/api/v1/auth/password` | U; `{currentPassword,newPassword}` → no body | Verify current credential, policy and recent authentication; revoke other sessions per selected policy; 204; F27 |
| A53 C Begin phone change | POST `/api/v1/auth/phone-changes` | U; `{newPhone}` → `{challengeId,expiresAt}` | Normalize Sri Lankan number, differ from existing, rate limit; send proof through selected identity service; 202; F27 |
| A54 C Confirm phone change | POST `/api/v1/auth/phone-changes/{challengeId}/confirmation` | same U; `{code}` → `{phone,verified:true}` | Expiring limited-attempt single-use challenge bound to account/number; atomic update; 200; F27 |

No new endpoint is proposed for changing a tab, calendar week, local draft, text visibility, requesting device permission, launching a phone call/Maps, sharing a profile link, rendering a bill, selecting language or showing a dialog. Catalog retrieval supports real service identity, not a separate API for tapping each category. Pagination/filter query parameters extend shared list endpoints; they are not separate screen-specific APIs.

## 5. Request and response DTO requirements

### Serialization and adaptation

Use C# request/response records separate from EF entities. JSON camelCase and string enums are proposed. Use `decimal` for money, PostgreSQL `numeric(14,2)`, currency `LKR`; never use Flutter `double` as the financial authority. UTC event timestamps serialize ISO 8601; scheduling uses a local date and explicit `Asia/Colombo` time zone or start/end instants. Unknown enums and invalid dates fail validation rather than copying Flutter fallback defaults.

The examples retain actual Flutter fields where useful. IDs, versions, normalized status enums, service IDs, exact slot boundaries, currency, actor IDs and durable timestamps are backend additions. Asset paths/colors/IconData are presentation concerns; return safe avatar URLs and service IDs, with a Flutter adapter mapping these into the current models. Current models lack API parsing except selected local-storage models, so frontend integration work will be necessary later; none is performed here.

### Representative JSON payloads

**BookingCreateDto (A10); EstimateRequest (A09) uses providerId/serviceIds/location/otherServiceDescription from this structure without scheduling.** BD:13–19 currently has names, location string, date and display slot; service IDs/address/coordinates/time boundaries are proposed additions. Customer identity is absent from the write payload intentionally.

```json
{
  "providerId": "ravi_ac_01",
  "serviceIds": ["ac_repair"],
  "otherServiceDescription": null,
  "location": {
    "area": "Colombo 03, Colombo",
    "locationLabel": "Home",
    "fullAddress": "Example service address",
    "landmark": null,
    "latitude": 6.9085,
    "longitude": 79.8524
  },
  "scheduledDate": "2026-11-28",
  "startTime": "10:00:00",
  "endTime": "12:00:00",
  "timeZone": "Asia/Colombo"
}
```

**BookingDto (A10–A15/A20–A23):** maps BM fields, with server-created defaults. Full-address/contact fields are nullable/redacted for unauthorized viewers; flags describe the server projection and confer no authority. `serviceNames`, `category`, `providerName` and avatar are response/snapshot values, never trusted writes.

```json
{
  "id": "booking-opaque-id",
  "reference": "NF-88241",
  "providerId": "ravi_ac_01",
  "providerName": "Ravi AC Service",
  "providerAvatar": "https://media.example.invalid/providers/avatar.png",
  "serviceNames": ["AC Repair"],
  "category": "AC Repair",
  "location": "Colombo 03, Colombo",
  "locationLabel": "Home",
  "scheduledDate": "2026-11-28",
  "timeSlot": "10:00 AM – 12:00 PM",
  "startsAt": "2026-11-28T04:30:00Z",
  "endsAt": "2026-11-28T06:30:00Z",
  "status": "pendingConfirmation",
  "createdAt": "2026-11-26T04:00:00Z",
  "estimatedTotal": 3322.00,
  "approvedQuoteAmount": null,
  "isQuoteApproved": false,
  "isWorkFinished": false,
  "selectedPaymentMethod": null,
  "paymentStatus": "pending",
  "isSimulated": false,
  "otherServiceDescription": null,
  "hasSavedBill": false,
  "billReference": null,
  "serviceProgress": null,
  "cancellationDateTime": null,
  "cancelledBy": null,
  "cancellationReason": null,
  "refundStatus": null,
  "fullAddress": null,
  "landmark": null,
  "latitude": null,
  "longitude": null,
  "customerName": null,
  "customerPhone": null,
  "isContactAuthorized": false,
  "isLocationAuthorized": false,
  "version": "v1"
}
```

**EstimateDto:** example uses labor 3,000 and TR's Ravi distance-based setting (base 250 + 1.2 ×60 =322). It deliberately differs from PR's fixed 180 travel fixture. The backend must resolve this conflict, not silently copy both pricing sources.

```json
{
  "providerId": "ravi_ac_01",
  "items": [{"serviceId":"ac_repair","serviceName":"AC Repair","labourCharge":3000.00}],
  "transportFee": 322.00,
  "distanceKm": 1.2,
  "ratePerKm": 60.00,
  "baseFee": 250.00,
  "total": 3322.00,
  "currency": "LKR",
  "requiresQuote": true,
  "customLaborPriced": false
}
```

`requiresQuote` describes the recommended final-price approval gate; confirm whether every booking requires a quote. For a custom-only request, return `total:null` (or explicitly labeled known-cost subtotal) rather than presenting travel-only cost as a complete estimate.

**QuoteCreateDto / QuoteDto (conditional):** normalized category enum maps Q's substring-based Labour/Materials/Inspection/Travel categories. Replacement parts are explicitly separate or classified as exempt materials. PQ:305 also offers **Custom Item**, described as additional service/parts. A custom description cannot determine commission eligibility: require an explicit labor/materials/replacementParts/inspection/travel classification before approval. This is an added integrity requirement, not an existing field in the quote editor.

```json
{
  "items": [
    {"category":"labor","description":"Repair labor","amount":15000.00},
    {"category":"materials","description":"Replacement components","amount":2000.00}
  ]
}
```

```json
{
  "id":"quote-opaque-id",
  "requestId":"booking-opaque-id",
  "serviceTitle":"AC Repair",
  "items":[
    {"id":"item-1","category":"labor","description":"Repair labor","amount":15000.00},
    {"id":"item-2","category":"materials","description":"Replacement components","amount":2000.00}
  ],
  "total":17000.00,
  "currency":"LKR",
  "savedAt":"2026-11-26T05:00:00Z",
  "isSent":true,
  "status":"awaitingCustomerApproval",
  "version":"v1"
}
```

**PaymentSessionDto, PaymentDto and InvoiceDto:** these are proposed adaptations of BM/BILL and EM rather than existing Dart payment DTOs. Online payment/session routes must return authoritative state; a redirect or frontend success page is not confirmation.

```json
{
  "paymentSessionId":"ps-opaque-id",
  "bookingId":"booking-opaque-id",
  "amount":17000.00,
  "currency":"LKR",
  "method":"card",
  "status":"pending",
  "checkoutUrl":"https://checkout.example.invalid/session",
  "expiresAt":"2026-11-26T06:00:00Z",
  "isSimulated":false
}
```

```json
{
  "id":"payment-opaque-id",
  "bookingId":"booking-opaque-id",
  "amount":17000.00,
  "currency":"LKR",
  "method":"cash",
  "status":"paid",
  "paidAt":"2026-11-28T07:00:00Z",
  "receiptReference":"REC-2026-1001",
  "isSimulated":false
}
```

```json
{
  "id":"invoice-opaque-id",
  "bookingId":"booking-opaque-id",
  "billReference":"INV-88241",
  "issuedAt":"2026-11-28T06:30:00Z",
  "items":[
    {"category":"labor","description":"Repair labor","amount":15000.00},
    {"category":"materials","description":"Replacement components","amount":2000.00}
  ],
  "total":17000.00,
  "currency":"LKR",
  "selectedPaymentMethod":"cash",
  "paymentStatus":"paid",
  "isSimulated":false
}
```

**EarningsRecordDto / EarningsSummaryDto / SettlementDto:** EM's financial concepts stay separate. Example for completed paid labor 15,000, exempt materials 2,000 and verified commission collection 500:

```json
{
  "id":"booking-opaque-id",
  "jobReference":"NF-88241",
  "serviceName":"AC Repair",
  "serviceCategory":"AC Repair",
  "completionDate":"2026-11-28T06:40:00Z",
  "paymentDate":"2026-11-28T07:00:00Z",
  "laborAmount":15000.00,
  "materialsAmount":2000.00,
  "paymentStatus":"paid",
  "paymentMethod":"cash",
  "totalCustomerInvoice":17000.00,
  "amountPaid":17000.00,
  "remainingCustomerPayment":0.00,
  "totalCommissionAssessed":1750.00,
  "commissionCollected":500.00,
  "commissionOutstanding":1250.00,
  "commissionSettlementStatus":"partiallySettled",
  "netLaborEarnings":13250.00,
  "totalProviderEntitlement":15250.00,
  "breakdowns":[
    {"portionAmount":10000.00,"ratePercentage":10,"commissionAmount":1000.00},
    {"portionAmount":5000.00,"ratePercentage":15,"commissionAmount":750.00}
  ]
}
```

```json
{
  "period":"all",
  "totalPaidLaborEarnings":15000.00,
  "totalAssessedCommission":1750.00,
  "totalNetLaborEarnings":13250.00,
  "completedAndPaidJobsCount":1,
  "totalPendingCustomerPayment":0.00,
  "totalCommissionOutstanding":1250.00,
  "totalCommissionCollected":500.00
}
```

```json
{
  "id":"settlement-opaque-id",
  "settlementReference":"SETTLE-2026-001",
  "amount":500.00,
  "method":"bankTransfer",
  "receiptReference":"example-bank-reference",
  "status":"pendingVerification",
  "allocations":[],
  "isSimulated":false
}
```

That last example is a **new submission**, not the already-collected 500 in the earnings example. Only verified allocation rows increment collected commission. Return settlementDate/verifiedAt when applicable. Do not label provider entitlement as money actually paid out: no payout implementation is evidenced.

### Remaining DTO schemas and samples

Every listed field is required unless marked `?`; null means absent/unavailable, not a fixture fallback. Collection wrappers follow section 4.

| DTO | Fields and representative JSON |
|---|---|
| SessionDto | Proposed identity result: `{"accessToken":"<token>","refreshToken":"<refresh-token>","expiresIn":900,"user":{"id":"user-id","roles":["provider"]}}`. Token lifetime is illustrative, not selected policy. Never log actual tokens. |
| CatalogDto | `{"categories":[{"id":"ac","name":"AC Repair","services":[{"id":"ac_repair","name":"AC Repair"}]}]}`. Catalog IDs added; labels derive from fixtures. |
| ProviderSummaryDto | PM/TP fields: `{"id":"ravi_ac_01","name":"Ravi AC Service","category":"AC Repair","avatarUrl":null,"rating":4.8,"reviewCount":110,"distanceKm":1.2,"isAvailable":true,"services":["AC Repair"]}`. Rating/count examples illustrative; production derived from reviews. Distance nullable if unresolved. |
| ProviderDto | Summary plus `isVerified:boolean, completedJobs:int, experienceYears:string, positiveReviewsPercent:decimal?, about:string, serviceAreas:string[], phone?:string, sampleReviews:ReviewDto[]`. Convert numeric aggregates to display strings in Flutter rather than storing formatted values. |
| OwnProviderDto | ProviderDto plus `bio,avatarId?,version`; private settings read through their endpoints. Verification remains read-only. |
| ProviderServicesDto | `{"serviceIds":["plumbing","electrical"],"services":[{"id":"plumbing","name":"Plumbing"}],"experience":"5 - 10 years","bio":"Home service professional","version":"v1"}`. Preserve allowed experience choices from MS; decide mapping to public experienceYears. |
| TransportSettingsWriteDto | `{"feeType":"distanceBased","fixedFee":400.00,"baseFee":250.00,"chargePerKm":60.00}`. TransportSettingsDto adds providerId/version. Matches TF names. |
| ServiceAreaDto | `{"radiusKm":15,"areas":["Colombo 05","Colombo 06","Dehiwala"],"version":"v1"}`. Normalized area IDs may replace names once coverage policy selected. |
| AvailabilityDto | `{"selectedDays":[1,2,3,4,5,6],"startTime":"09:00:00","endTime":"19:00:00","timeZone":"Asia/Colombo","vacationMode":false,"vacationStartDate":null,"vacationEndDate":null,"emergencyPause":false,"version":"v1"}`. |
| BookingPageDto | `items:BookingDto[],nextCursor?:string,counts:{pending:int,active:int,completed:int,cancelled:int}`. Counts follow requesting role's view semantics. Provider request cards derive request title/service/time/badge from these records rather than separate mock request IDs. |
| DashboardDto | `{"pendingRequestCount":2,"activeJobsCount":3,"upcomingToday":[],"averageRating":4.8,"reviewCount":10,"netPaidLaborEarnings":13250.00,"currency":"LKR"}`. Values illustrative, not fixture assertions. |
| ReviewDto / ReviewPageDto | CR + REV union: `{"id":"review-id","providerId":"provider-id","completedJobId":"booking-id","reviewerName":"Customer display name","initials":"CD","avatarUrl":null,"rating":5,"date":"2026-11-28T08:00:00Z","serviceName":"AC Repair","comment":"Service completed well","isVerifiedCustomer":true}`. Public projection need not expose internal booking ID. Page adds `summary:{averageRating,totalReviews,starCounts}`. `feedback` maps to comment. |
| ConversationDto | `{"id":"conversation-id","bookingId":"booking-id","otherParticipant":{"displayName":"Ravi AC Service","avatarUrl":null}}`. Customer/provider IDs are server-derived; no API to choose arbitrary recipient. |
| MessageDto | `{"id":"message-id","conversationId":"conversation-id","text":"Please ring the bell.","senderRole":"customer","sentAt":"2026-11-28T04:00:00Z"}`. Flutter derives isCustomer/isFromProvider/timeString. |
| NotificationDto | `{"id":"notification-id","conversationId":"conversation-id","sender":"Customer","message":"Please ring the bell.","createdAt":"2026-11-28T04:00:00Z","isUnread":true,"readAt":null,"type":"message","bookingId":"booking-id"}`. Job updates may have no conversation/sender. NotificationPageDto adds unreadCount. |
| NotificationPreferencesDto | `{"jobUpdates":true,"messages":true}`. No promotions/subscription field. |

Recommended bounded strings: name 120; bio 500; area/label 200/50; full address 1,000; custom request/cancellation/completion notes 2,000; quote item description 500; message 4,000. Validate collection sizes, monetary range and finite numeric values. These limits require agreement but make an initial API contract reviewable.

## 6. PostgreSQL database requirements

**All tables below are proposed. No schema or migration was found or created.** Use a NearFix-owned schema or equivalently strict module ownership; do not mix commercial finance with RescueLink records.

### Notation and shared constraints

- **[F]** means the concept/field exists in Flutter, even if normalized or renamed. **[A]** means a backend integrity/security addition. **[D]** means derived; do not persist as an independent mutable truth.
- `!` = NOT NULL; `?` = nullable. Every table lists its key. Unless otherwise stated, IDs are `uuid! [A]` primary keys, replacing display strings. `created_at timestamptz! [A]` defaults to server time. Mutable aggregate roots add `updated_at timestamptz! [A]` and `version bigint! [A]` for optimistic concurrency.
- Foreign keys use `ON DELETE RESTRICT` for commercial/audit records. Cascading deletion is acceptable only for replaceable dependent settings before any retention constraints; do not delete paid history through profile deletion.
- Amounts are `numeric(14,2)` with nonnegative checks; currency `char(3)! [A]` constrained to LKR initially. Timestamp fields are `timestamptz`, schedule dates `date`, local hours `time without time zone`. Store enum values as constrained text or equivalent controlled enum; EF mappings must match contracts.
- Index all frequently joined foreign keys explicitly where listed. Protect PII with narrow projections and database privileges. No browser direct access to financial tables is implied by hosting on Supabase.

### Identity, provider and catalog tables

| Table / purpose / evidence | Columns, keys and relationships | Constraints and indexes |
|---|---|---|
| `users` — trusted identity mapping; core auth TODO, BM:81–82 | `id uuid PK [A]`, `issuer text! [A]`, `subject text! [A]`, `display_name varchar(120)! [F]`, `phone varchar(20)? [F]`, `phone_verified_at timestamptz? [A]`, `created_at [A]`. Roles supplied by trusted identity policy; if local multi-role assignments are needed, use identity framework role tables. | Unique `(issuer,subject)`; normalized phone uniqueness only if selected as login identifier. No plaintext password or OTP. Existing identity service may own these fields; avoid duplicate authoritative identity stores. |
| `providers` — own/public profile; PM, EP, SA | `id uuid PK [A]`, `user_id uuid! FK users UNIQUE [A]`, `public_reference text! UNIQUE [F]`, `name varchar(120)! [F]`, `bio varchar(500)! [F]`, `experience_band varchar(50)! [F]`, `is_verified boolean! default false [F]`, `avatar_object_key text? [A]`, `radius_km numeric(6,2)! [F]`, `base_latitude double precision? [A]`, `base_longitude double precision? [A]`, timestamps/version [A]. Public base coordinates must not expose a home address. | Nonblank name; radius 1–30; coordinates paired, lat −90..90/lon −180..180. Index user_id via unique. Rating/completedJobs/positiveReviewsPercent/availability/distance [D], not authoritative columns. Base location capture is an unresolved UI/data-source need. |
| `categories` — category catalog; choose_service_screen, PM | `id uuid PK [A]`, `code varchar(80)! UNIQUE [A]`, `name varchar(120)! [F]`, `is_active boolean! [A]`. | Unique code; no colors, painter geometry or asset bytes. Catalog maintenance UI is not in scope. |
| `services` — service catalog; PM:5, MS | `id uuid PK [A]`, `category_id uuid! FK categories [F]`, `code varchar(80)! UNIQUE [A]`, `name varchar(120)! [F]`, `is_active boolean! [A]`. | Index category_id; unique category/name if names are canonical. |
| `provider_services` — offerings/indicative labor; PM/PR/MS | `provider_id uuid! FK providers [F]`, `service_id uuid! FK services [A]`, `indicative_labor numeric(14,2)? [F]`, `is_active boolean! [A]`; composite PK `(provider_id,service_id)`. | Nonnegative labor when known; index `(service_id,is_active,provider_id)` for discovery. Rate editing absent; establish initial pricing source rather than inventing provider price UI. |
| `provider_areas` — named coverage; PM/SA | `provider_id uuid! FK providers [F]`, `area_name varchar(200)! [F]`, `normalized_area_key varchar(200)! [A]`; PK `(provider_id,normalized_area_key)`. | Unique normalized names per provider; index normalized_area_key. A separate places table is unnecessary until an authoritative location catalog is selected. |
| `availability` — current recurring schedule and one vacation period; AV | `provider_id uuid PK/FK providers [A]`, `working_days smallint[]! [F]`, `start_time time! [F]`, `end_time time! [F]`, `time_zone text! default 'Asia/Colombo' [A]`, `vacation_mode boolean! [F]`, `vacation_start date? [F]`, `vacation_end date? [F]`, `emergency_pause boolean! [F]`, timestamps/version [A]. | Nonempty distinct days in 1..7, end>start; paired ordered dates. One row per provider matches UI; no recurring-calendar or multi-vacation tables yet. |
| `transport_settings` — fee configuration; TF/TR | `provider_id uuid PK/FK providers [F]`, `fee_type varchar(20)! [F]`, `fixed_fee numeric(14,2)! [F]`, `base_fee numeric(14,2)! [F]`, `charge_per_km numeric(14,2)! [F]`, timestamps/version [A]. | fee_type in free/fixed/distanceBased; nonnegative amounts. No stored preview-distance slider value. |

### Booking, quote and bill tables

| Table / purpose / evidence | Columns, keys and relationships | Constraints and indexes |
|---|---|---|
| `bookings` — one request/job lifecycle; BD/BM/B | `id uuid PK [A]`, `reference varchar(40)! UNIQUE [F]`, `customer_id uuid! FK users [A]`, `provider_id uuid! FK providers [F]`, `status varchar(30)! [F]`, `location varchar(200)! [F]`, `location_label varchar(50)! [F]`, `full_address varchar(1000)? [F]`, `landmark varchar(200)? [F]`, `latitude double precision? [F]`, `longitude double precision? [F]`, `starts_at timestamptz! [A]`, `ends_at timestamptz! [A]`, `time_zone text! [A]`, `other_service_description varchar(2000)? [F]`, `estimated_total numeric(14,2)? [F]`, `currency char(3)! [A]`, `selected_payment_method varchar(20)? [F]`, `service_progress varchar(30)? [F]`, `work_started_at timestamptz? [A]`, `work_finished_at timestamptz? [F normalized]`, `completion_confirmed_at timestamptz? [A]`, `completion_notes varchar(2000)? [F input currently discarded]`, `cancelled_at timestamptz? [F]`, `cancelled_by_user_id uuid? FK users [F normalized]`, `cancellation_reason varchar(2000)? [F]`, `is_simulated boolean! default false [F]`, timestamps/version [A]. | Status allowlist BM; end>start; coordinate checks; FK ownership. Index `(customer_id,status,created_at DESC)`, `(provider_id,status,starts_at)`. Concurrency control for overlapping reservations depends on single-provider capacity decision; transaction locking minimum, optional exclusion constraint after capacity confirmed. Payment/refund status, approval flag/amount, contact/location authorization, work-finished boolean and bill existence [D]. |
| `booking_services` — chosen service snapshots; BD/BM | `id uuid PK [A]`, `booking_id uuid! FK bookings [A]`, `service_id uuid? FK services [A]`, `service_name varchar(120)! [F]`, `category_name varchar(120)! [F]`, `estimated_labor numeric(14,2)? [F]`. | Index booking_id; unique `(booking_id,service_id)` for nonnull service IDs. Custom-only text belongs to booking; do not create a global service for each request. Snapshot protects history when catalog labels change. |
| `booking_events` — transitions/decisions audit; B/NR cancellation record | `id uuid PK [A]`, `booking_id uuid! FK bookings [A]`, `actor_user_id uuid? FK users [A]`, `event_type varchar(40)! [A]`, `from_status varchar(30)? [A]`, `to_status varchar(30)? [A]`, `reason varchar(2000)? [F]`, `occurred_at timestamptz! [F]`, `operation_key text? [A]`. | Index `(booking_id,occurred_at,id)`; unique operation_key when supplied. Append-only; trusted system events may have null actor with explicit system event type. |
| `quotes` — conditional versioned approval; Q/PQ | `id uuid PK [A]`, `booking_id uuid! FK bookings [F normalized requestId]`, `revision int! [A]`, `status varchar(40)! [F]`, `sent_at timestamptz? [F]`, `decided_at timestamptz? [A]`, `decided_by uuid? FK users [A]`, `total numeric(14,2)! [F]`, `currency char(3)! [A]`, `created_at timestamptz! [F savedAt]`, version [A]. | Unique `(booking_id,revision)`; at most one accepted active quote per booking (partial unique index or explicit approved-version reference). Total equals item sum transactionally. Revision>0. Conditional table/workflow. |
| `quote_items` — conditional itemization; Q:2–12 | `id uuid PK [F]`, `quote_id uuid! FK quotes [A]`, `position int! [A]`, `category varchar(30)! [F]`, `description varchar(500)! [F]`, `amount numeric(14,2)! [F]`. | Unique `(quote_id,position)`; category labor/materials/replacementParts/inspection/travel; nonnegative; zero-price policy unresolved. |
| `invoices` — issued commercial snapshot; BILL/BM | `id uuid PK [A]`, `booking_id uuid! FK bookings UNIQUE [A]`, `quote_id uuid? FK quotes [A]`, `reference varchar(50)! UNIQUE [F]`, `issued_at timestamptz! [A]`, `total numeric(14,2)! [F]`, `currency char(3)! [A]`, `is_simulated boolean! [F]`. | One current invoice per booking initially; revisions/credit notes need confirmation if required. Never issue from mutable client estimate as final accepted amount. |
| `invoice_items` — immutable labor/material/travel amounts; Q, EM | `id uuid PK [A]`, `invoice_id uuid! FK invoices [A]`, `position int! [A]`, `category varchar(30)! [F]`, `description varchar(500)! [F]`, `amount numeric(14,2)! [F]`. | Unique `(invoice_id,position)`, same category allowlist; total checked transactionally. Freeze itemization before payment/commission. No stored generated PDF required. |

### Payments, commission and communication tables

| Table / purpose / evidence | Columns, keys and relationships | Constraints and indexes |
|---|---|---|
| `payments` — payment attempts and verified receipts; BM/OP/EM/ES | `id uuid PK [A]`, `invoice_id uuid! FK invoices [A]`, `method varchar(20)! [F]`, `status varchar(30)! [F normalized]`, `amount numeric(14,2)! [F]`, `currency char(3)! [A]`, `gateway_reference text? [A]`, `receipt_reference text? [F]`, `confirmed_by uuid? FK users [A]`, `paid_at timestamptz? [F]`, `is_simulated boolean! [F]`, `created_at [A]`. | Index invoice_id/status; unique gateway_reference when present; paid_at only for confirmed payment. Initial full-payment design prevents multiple successful full receipts for same invoice. No PAN/CVV, wallet password or raw callback secrets. Callback dedupe keys in idempotency/integration event store below. |
| `commission_assessments` — one assessment per eligible job; CC/EM | `id uuid PK [A]`, `booking_id uuid! FK bookings UNIQUE [A]`, `invoice_id uuid! FK invoices [A]`, `eligible_labor numeric(14,2)! [F]`, `tier1_amount numeric(14,2)! [F]`, `tier2_amount numeric(14,2)! [F]`, `tier3_amount numeric(14,2)! [F]`, `total_assessed numeric(14,2)! [F]`, `policy_version text! [A]`, `assessed_at timestamptz! [A]`. | Eligibility cannot be a simple row CHECK across other tables: enforce in a transaction/service and invariant tests. Tier sum=total; unique booking prevents double assessment. Collected/outstanding/net [D]. |
| `commission_settlements` — verified or pending collections; EM/ES | `id uuid PK [A]`, `provider_id uuid! FK providers [A]`, `reference text! UNIQUE [F]`, `amount numeric(14,2)! [F]`, `method varchar(30)! [F]`, `receipt_reference text? [F]`, `status varchar(30)! [F normalized + pendingVerification/rejected A]`, `submitted_at timestamptz! [A]`, `verified_at timestamptz? [A]`, `external_reference text? [A]`, `is_simulated boolean! [A]`. | amount>0; index `(provider_id,status,submitted_at)`; unique trusted external_reference when present. Pending submission is not collected revenue. |
| `settlement_allocations` — partial/multi-job reconciliation; ES:346–373 | `settlement_id uuid! FK commission_settlements [A]`, `assessment_id uuid! FK commission_assessments [A]`, `amount numeric(14,2)! [F]`; composite PK. | amount>0; index assessment_id; transactional checks allocation sum≤settlement and cumulative verified collections≤assessment. Provider must match every allocated booking. |
| `reviews` — unified display source; CR/REV | `id uuid PK [F]`, `booking_id uuid! FK bookings UNIQUE [F completedJobId]`, `customer_id uuid! FK users [A]`, `provider_id uuid! FK providers [F]`, `rating smallint! [F]`, `comment varchar(2000)! [F]`, `created_at timestamptz! [F]`. | Rating 1–5 proposed to match provider star UI; CR uses double so half-stars need decision. Index `(provider_id,created_at DESC,id)` and `(provider_id,rating,created_at)`. Verified badge derived from completed owned booking; no client boolean. Write path conditional. |
| `conversations` — shared booking chat; CHAT/CCHAT | `id uuid PK [F]`, `booking_id uuid! FK bookings UNIQUE [A]`, `created_at [A]`. Participants derive from booking. | Do not add arbitrary chat memberships unless pre-booking/provider-inbox scope confirmed. |
| `messages` — persisted text; DemoChatMessage/CCHAT | `id uuid PK [F]`, `conversation_id uuid! FK conversations [F]`, `sender_user_id uuid! FK users [A]`, `text varchar(4000)! [F]`, `sent_at timestamptz! [F normalized time]`, `client_operation_key text! [A]`. | Nonblank; index `(conversation_id,sent_at,id)`; unique `(sender_user_id,client_operation_key)`. No attachment table for a simulated button. |
| `notifications` — recipient inbox/read state; NOT | `id uuid PK [F]`, `recipient_user_id uuid! FK users [A]`, `type varchar(30)! [A]`, `booking_id uuid? FK bookings [A]`, `conversation_id uuid? FK conversations [F]`, `message varchar(2000)! [F]`, `created_at timestamptz! [F normalized time]`, `read_at timestamptz? [F normalized unread]`, `event_key text! [A]`. | Unique `(recipient_user_id,event_key)`; index `(recipient_user_id,created_at DESC,id)`, optional partial unread index. Sender display derived or safe snapshot. |
| `notification_preferences` — two toggles; notification_preferences_screen | `user_id uuid PK/FK users [A]`, `job_updates boolean! default true [F]`, `messages boolean! default true [F]`, updated_at/version [A]. | One row per user; absent row uses defined defaults. |

### Operational persistence and data not to store

An `idempotency_records` store is a **recommended infrastructure addition** for duplicate-sensitive commands: `(principal_scope text!, route_scope text!, key text!)` composite PK; `request_hash text!`, `result_resource_id uuid?`, `http_status smallint?`, `expires_at timestamptz!`, `created_at timestamptz!`; unique integration event scope/key for trusted callbacks. Store minimal result references rather than credential-bearing responses. Index expiry for cleanup. If durable notification delivery is implemented asynchronously, an outbox is a conditional infrastructure mechanism, not a new product feature.

Identity session/refresh/challenge tables belong to the chosen identity service; do not create parallel password tables before that decision. Avatar bytes belong in restricted object storage, with one provider reference; a general media library table is unnecessary for this scope. Supabase Storage is optional, not established.

Do **not** persist filters, selected tabs, widgets, colors, icons, tap spotlight state, painted map geometry, password visibility, unsent draft UI state, time-ago strings, initials, estimated-distance preview slider values or duplicated dashboard aggregates. Booking payment status, commission outstanding, review average, unread boolean and provider availability are derived from canonical records. Avoid a separate `jobs` table duplicating bookings and a separate writable `earnings` table disconnected from invoices/payments.

## 7. Backend business logic

### 7.1 Discovery → estimate → request

Start when a customer selects a category/location/provider and confirms a draft (F02–F07). Resolve active catalog/service/provider records, canonical location and coverage; calculate indicative labor plus one travel fee. Validate the provider's current availability and slot at submission time, not only discovery time. In one transaction create booking, service snapshots, initial audit event and associated conversation when permitted. Unique server reference and idempotency prevent double booking on retries. Fail with field errors, missing provider, uncovered location or slot conflict; never manufacture provider/price records to make the UI proceed.

Coverage currently uses case-insensitive substring matching and a special Colombo match (BC:91–105). This is insufficient as an authoritative geographic rule. Decide named-area matching versus radius from a provider base, and road versus straight-line distance. The device location action does not obtain a real position: even granted permission applies demo Colombo (LOC:133–156). Production must distinguish manually entered, resolved and simulated coordinates. No GPS acquisition API is needed.

### 7.2 Directed request acceptance/decline/cancel

Start from assigned provider inbox or customer cancellation (F09/F10). Proposed initial model: each booking targets one provider, matching BD.providerId. Accept requires pending state and assignment; lock/version-check and recheck availability, then set confirmed and audit. **Acceptance does not imply quote approval.** Decline records provider reason/time and removes that request from the provider inbox by booking ID. Proposed customer projection is cancelled; reassignment/multi-provider dispatch is an unresolved extension, not mandatory.

Customer cancel currently rejects only completed/cancelled records (B:312–315), so it can cancel in-progress work. Confirm the production policy before enforcing fees/refunds. Preserve existing payment evidence on cancellation; do not erase it or claim refund completed. A repeated idempotent cancellation returns the same outcome, while a distinct invalid transition fails. NR removes cards by effective ID **or title**; production must never remove unrelated jobs sharing a title.

### 7.3 Quote and work lifecycle — decisions required

A coherent proposed lifecycle is:

```text
pendingConfirmation -> confirmed -> inProgress -> completed
       |                   |            |
       +---- cancelled ----+------------+  (in-progress cancellation policy pending)

quote: awaitingCustomerApproval -> approved OR rejected
work: notStarted -> started -> finished
customer acknowledgment: unconfirmed -> confirmed
payment: pending -> paid (separate from work/completion)
commission: notAssessed -> assessed; collection: none -> partial -> settled
```

The displayed BookingStatus enum remains the five BM values. Additional work-finished/customer-confirmed timestamps prevent ambiguous booleans. **Proposed decision:** provider finish records workFinished; customer acknowledgment marks completed. B.completeJob currently marks completed immediately, whereas SC also marks completed. Confirm the authoritative completion event before implementation. Quotes and provider transition triggers need frontend/product completion; do not advertise the entire flow as present.

If enabled, assigned provider sends itemized version, server validates categories/amounts and sums total; customer approves exact version; immutable approved price controls invoice/payment. Revisions invalidate prior pending versions and cannot overwrite a paid invoice. Unknown state, wrong actor, stale approval, cancellation or missing finished-work evidence fails. A general `PATCH booking` accepting arbitrary status/amount/owner is prohibited.

### 7.4 Payment, invoice and completion

Start with payment-method choice or payment after approved quote/finished work (F15–F17/F19). Method selection is only a preference. Issue an invoice from approved, frozen line items via a domain operation (for example when quote-approved work is finished); A26 reads it. The invoice issuance trigger is a required decision because current bill UI writes merely on opening. Never create paid records through GET.

For online payment, create a server-priced gateway session, confirm only from authenticated gateway evidence, and reconcile duplicate/out-of-order events. Customer callback/redirect is not proof. For cash, the UI allows provider “Record Customer Payment”; decide whether provider attestation suffices or customer/staff confirmation is needed. Record evidence/actor and the full invoice amount once. Current earnings model supports all-or-nothing customer payment, not partial customer receipts. Partial **commission** settlement does exist. Do not add split customer payments by analogy.

Completion confirmation validates quote and work evidence, stores the notes currently ignored by SC, and updates only completion state. SC:85–90 treats any Card/Wallet method as paid and SC:179 writes paid on that basis; BILL:102–108 has a similar heuristic. This is a critical discrepancy: payment method is never payment evidence. Persist actual pending/paid state and make the frontend display that response.

### 7.5 Commission and earnings

For each completed and paid **NearFix commercial job**, let L be the final eligible labor amount:

```text
C(L) = 0.10 × min(L, 10000)
     + 0.15 × min(max(L - 10000, 0), 40000)
     + 0.20 × max(L - 50000, 0)
```

Separately itemized materials and replacement parts are excluded. Apply per job, never to the provider's aggregate monthly labor. No subscriptions, paid listings or sponsorship revenue. Travel and inspection exist in Q but the supplied commission policy only defines eligible labor: **do not silently classify these charges as labor or materials**; confirm their eligibility and provider-entitlement treatment.

CC matches the specified tier thresholds/rates. EM:118 only conditions calculation on isPaid because its records assume completed jobs; it cannot independently prove completion. The backend must explicitly verify completed + paid + commercial and exclude demo records. Upon either completion or payment event, assess once only if both predicates are now true. Use decimal arithmetic and a documented two-decimal rounding convention (proposed rounding final per-job total, midpoint away from zero; confirm before release).

Store the assessed amount/policy version and derive collected from verified allocations. Outstanding = assessed − collected; prevent overcollection, do not merely clamp a bad ledger to zero. Net labor = paid eligible labor − assessed commission. With materials-only extras, provider entitlement = net labor + reimbursable materials; it is not evidence of payout. Failed/pending/unpaid/cancelled work contributes no new eligible commission. Refund/reversal treatment after assessment needs a defined adjustment process; do not rewrite historical receipts or invent refund status.

Settlement starts with provider amount/method/reference, remains pendingVerification until trusted reconciliation, then allocates atomically to own outstanding jobs. ES uses list order for allocation and permits overcollection at its low-level helper; production should use deterministic oldest-assessment-first ordering (proposed), enforce totals under lock and reject duplicates. The existing UI's instant success is simulated, not proof of receipt. Separate completion time, customer payment time, assessment time and actual collection time.

### 7.6 Settings, contact privacy, messages and reviews

Provider settings are owner-only. Saving profile/services/transport/availability updates durable records and invalidates appropriate discovery caches; historical booking/invoice snapshots remain stable. Availability changes should affect new requests without silently deleting existing obligations. Server verification status cannot be set by edit profile. EP's bio and MS's bio are separate demo stores; use one canonical provider bio unless product explicitly wants different fields.

JD's authorization flags are only local UI behavior. Backend detail projection must omit private location/contact until authorized under the selected booking/quote state policy, and remove access after cancellation where policy requires. UI hiding cannot protect payloads already returned. Opening Maps/tel then uses authorized data locally. Do not introduce a call-placement backend or live provider location tracking: neither is supported here.

Messages start from a booking chat or notification; validate participants, persist text once with server timestamp, create recipient notification after commit and persist read state when opened. The two demo chat stores must become one history. No typing indicators, delivery receipts, live presence, attachment processing or pre-booking public chat are mandatory. Polling existing list endpoints can support the first integration; real-time transport is a separate decision.

Review reading and aggregation are required. Creation is conditional because no submission screen invokes REV.addCustomerReview. If later enabled, only the completed booking's customer can submit once; provider, service and verified flag derive from booking. Do not expose a write-review endpoint as mandatory or let providers author their own customer reviews. Resolve the two existing fixture data sources and rating integer/double mismatch before migration.

### 7.7 Discrepancies that must not become backend rules

| Evidence | Current discrepancy | Backend disposition |
|---|---|---|
| BM:27–31; B:237–259 | New request inherits isQuoteApproved=true and isWorkFinished=true | Explicit false/unset defaults; server lifecycle only |
| B:438–439,455–467 | Accept sets quote approved; new accepted demo record hardcodes Ravi and 3,500 | Derive assigned provider; quote decision separate; no fixture price |
| PR:1668–1713 vs TF/TR | Estimate travel distance×150 versus configurable base+rate | Select single authoritative fee source; snapshot applied calculation |
| BILL:254–256 | Bill hardcodes travel to 800 and derives labor by subtracting it; for totals ≤800, displayed components can exceed total | Render actual invoice items; never use this reconstructed labor as commission basis |
| PQ:305–306; Q:50–64 | Custom Item may represent service or parts but is absent from labor/material substring totals | Require explicit financial category before approval/assessment; preserve custom description |
| BS:114–117 vs BM:98–105 | inProgress displays “On the Way” in one tracker but “Work in Progress” elsewhere | Define serviceProgress separately or standardize mapping; no live tracking claim |
| B:338–343 | “Today/Tomorrow” string can override actual date | Use scheduled instants in Asia/Colombo; format labels client-side |
| provider_schedule_jobs_screen:165–167 | Upcoming includes pending though comment says confirmed | Confirm intended view; document predicate in contract |
| SC:85–90,179; BILL:102–108 | Card/wallet choice interpreted as paid | Use verified payment ledger only |
| ES:18–94 vs B | Provider earnings independent of actual booking changes | One canonical commercial ledger; derive all dashboards |
| EM:18–24 | pending/partial/settled/unsettled/partiallySettled overlap | Normalize settlement enum; keep pending verification distinct |
| PQ:155–165 | Empty/zero line values pass while notice says positive | Agree zero/blank rule; reject nonfinite/negative values |
| PR:1148 onward; BS:54–73 | Unknown IDs produce fabricated provider or fallback booking | 404 and real empty/error states |
| NR:372; REV:58; B:455; TR:18 | provider_rahul/default_provider/ravi_ac_01 do not represent one authenticated identity | Canonical user/provider mapping; no implicit ownership from IDs |
| SC:35,149–188 | Completion notes input never persisted | Persist notes on acknowledgment if retained in product |

## 8. Authentication and authorization requirements

Authentication is a foundational requirement, but the exact login/onboarding provider is unimplemented. Select external issuer versus ASP.NET identity before implementing session routes. JWT validation must verify signature, issuer, audience, expiry and intended token type. Use least-privilege database credentials on the API server; never embed database connection strings, signing keys, service-role keys or gateway secrets in Flutter, report examples, URLs or logs. Use secure device token storage when frontend integration occurs; current secure-storage file is a TODO.

| Resource/action | Authorized principal | Required enforcement |
|---|---|---|
| Public catalog/profile/reviews | Pub? policy or authenticated user | Public DTO only; no customer addresses, private base coordinates or private phone fields |
| Create/read/cancel/complete booking | Customer subject matches booking.customer_id | Query by owner and ID; no owner ID trusted from body/query |
| Provider inbox/accept/decline/work/earnings | Provider profile linked to JWT subject and booking.provider_id | Record-level scoping on every query and aggregate; no global local-store behavior |
| Quote approval | Booking customer | Exact current sent version; provider cannot approve on customer's behalf |
| Online payment confirmation | Verified gateway integration | Signature, unique event ID, reference/amount/currency verification; mobile token insufficient |
| Cash receipt | Assigned provider under chosen cash policy | Work/invoice checks, actor/time/evidence audit; cannot declare card paid |
| Commission collected | Trusted reconciliation process | Provider submission alone cannot create verified collection; allocation ownership and amount checks |
| Settings/avatar | Provider owner | Allowlisted writable fields; exclude roles, ratings, verification and arbitrary object keys |
| Conversation/message | Booking participants | Scope history and sends; client senderRole ignored |
| Notification/read/preferences | Recipient | Recipient scope in query/mutation; read another user's notification prohibited |

Use request allowlists, bounded inputs, EF parameterized queries and transaction boundaries; never concatenate search text into SQL. Apply rate limits to identity, booking, message, payment and upload operations. Prevent retries/concurrent taps from duplicating bookings, receipts, review writes (if enabled), assessments or settlements. Return concurrency conflicts consistently.

Uploads must enforce authenticated ownership, byte limit, actual content signature, safe decode/dimensions, metadata removal, generated file names and storage access policy. Do not accept executable/SVG/HTML uploads under an image extension or fetch arbitrary external avatar URLs. Profile attachment/removal must not allow deleting another provider's object. Browser-only picker selection requires a backend upload only when the user saves a persistent avatar.

For location/contact, minimize collection and exposure, avoid PII in logs/query strings, and agree retention and post-cancellation access rules. Identity changes need recent authentication and verified ownership of the new phone; prevent account enumeration and OTP replay if that workflow is chosen. Configure TLS, controlled CORS for Flutter Web and secret rotation. Supabase RLS must align with any direct client access if explicitly chosen; a server-only API can instead use restricted database roles with no client table access. RescueLink roles/data must never grant NearFix payment/commission authority.

## 9. Backend module dependencies

```text
Identity and authorization
  -> Provider profile + catalog + services + coverage + availability + transport
     -> Discovery + estimates
        -> Booking + provider request decisions + schedules
           -> Conditional quote approval + work-finished workflow
              -> Invoice + customer payment + completion acknowledgment
                 -> Commission assessment + provider earnings
                    -> Verified commission settlement

Booking -> participant-scoped conversations -> messages -> notification inbox/read state
Identity -> notification preferences
Completed booking -> review provenance -> ratings/review display
```

Read models such as dashboard, upcoming-today, earnings and public provider statistics should query/project shared domain records, not maintain unrelated writable stores. Notification creation may be transactional with its source operation or use an outbox; failed notification delivery must not duplicate a financial transaction. Payment and completion can arrive in either order; eligibility is reevaluated idempotently.

## 10. Prioritized backend development task list

1. **P0 — Resolve foundational contracts.** Confirm identity issuer, provider onboarding/verification authority, booking ownership mapping and customer/provider entry integration. Freeze identifier/status/error/time/money conventions. Deliver an agreed authorization matrix and OpenAPI skeleton, not invented login screens (F01/F27).
2. **P0 — Establish infrastructure and secure access.** Configure API/EF/Npgsql connection securely, module isolation, validation, structured redacted errors, concurrency/idempotency and audit. Establish test fixtures explicitly marked simulated; do not import source demo accounts as production identities.
3. **P1 — Catalog and provider settings.** Implement categories/services, canonical provider profile, service offerings, transport, coverage and availability (F02/F21–F23). Decide geographic center/distance and estimate price source. Public/owner projections must be separate.
4. **P1 — Discovery and authoritative estimates.** Implement A04–A09, consistent filters, real empty/not-found outcomes and custom-work pricing semantics (F03–F06).
5. **P1 — Booking and provider inbox.** Implement A10–A16, canonical customer/provider records, exact status predicates, conflict handling, decline/cancellation audit and scoped contact/location (F07–F12). Prove same booking appears across both roles.
6. **C/P1 — Resolve then implement quote/work gaps.** Decide whether disconnected quote screens enter launch scope, customer approval action, provider start/finish trigger and authoritative completion. Implement A17–A21 only under that confirmed workflow. These are blockers for honest payment/completion eligibility, not permission to assume an existing UI.
7. **P1 — Invoices and customer completion/payment records.** Implement A22/A23/A26 and cash confirmation policy/A29; store notes, immutable amounts and independent completion/payment state. Decide live gateway before A24/A25. Keep any demo mode isolated (F15–F17/F19).
8. **P1 — Commission and earnings.** Implement progressive per-job assessment, derived summary/history and verified settlement workflow A27–A32; agree rounding, travel/inspection and refund adjustments (F18/F20).
9. **P2 — Messaging and in-app notifications.** Implement A45–A51 with shared history, recipient ownership and duplicate protection. Confirm pre-booking conversation and push delivery separately (F24/F25).
10. **P2 — Review read model and remaining profile upload.** Implement A08/A33–A36, consistent provider metrics and secure images. Review creation stays conditional until a reachable submission journey is agreed (F21/F26).
11. **C — Identity settings completion and optional UX gaps.** Implement issuer-backed password/phone/logout only with the selected identity architecture; clarify bill export, attachments, mobile image selection and missing tabs independently.
12. **Release gate — End-to-end integration acceptance.** Exercise the checklist in section 14 against real API responses and remove frontend fixture fallbacks in a separately authorized implementation task. Do not release live finance while quote/work-state inputs are still mocked.

## 11. Skipped and incomplete functionalities

| Feature | Evidence/status | Scope treatment |
|---|---|---|
| Login/register/onboarding/role switch | ARAN authentication/role directories contain `.gitkeep`; auth services TODO | Required identity dependency; actual screens and enrollment workflows require confirmation |
| Provider entry from customer application | ROUTE has customer routes; PREVIEW independently launches dashboard | Integration gap, no backend endpoint solely to switch screens |
| Prepare quote/quote details | PQ exists and opens details; no inbound PrepareQuoteScreen caller in lib | Conditional feature, not reachable mandatory flow |
| Customer quote accept/reject UI | Q awaiting status and BM approval field exist; no decision screen/caller found | Required decision if quote gating retained; A19 conditional |
| Provider start/finish | B helpers only; no lib callers; JD Done navigates home | Do not claim implemented transitions; agree trigger first |
| Write customer review | REV add helper only, no lib caller; SC mentions pending Screen 13 at 188 | Read APIs required; write API and review-submission UI not mandatory |
| Customer home search/filter/menu/bell/location chip | nearfix_home_screen:102–145 snackbars | No mandatory search, filter configuration or customer notification-navigation API inferred from these buttons |
| Customer global chat/profile tabs | nearfix_home_screen:318–322; my_bookings_screen:423–433 coming-soon notices | Booking-specific chat is implemented separately; global tab features remain skipped |
| Password/phone/logout | Preview notices, no credential changes (section 3 evidence) | Partial; conditional identity contracts, not successful account operations |
| Camera/mobile gallery | EP:127–149 unsupported notices | Frontend device work pending; web avatar persistence remains a real requirement |
| Chat attachment | CCHAT:668 simulation notice | No attachment API/table mandated |
| Bill download | BILL:215 explicitly no file created | Export confirmation required; may render locally from InvoiceDto, no mandatory PDF endpoint |
| Customer/provider call differences | PP:280 and CCHAT:187 demo notices; JD:343 launches tel | Native dialing frontend; safe phone projection backend; no telephony service inferred |
| Sinhala selection | language_settings_screen:284 unavailable notice despite locale infrastructure | Frontend localization completion, not backend translation service |
| Service passport/commissions/jobs placeholder folders | `.gitkeep` in target tree | No additional features inferred; actual commission functionality resides under earnings |
| Refund execution/disputes | BM refundStatus display only; cancellation details read-only | Preserve truthful nullable status; refund provider/process/API not defined |
| Push notifications, background/offline sync | Core notification/connectivity TODO; no NearFix implementation | In-app inbox required; push and offline queue not mandatory |
| Recurring bookings, payouts, live tracking, admin portal | No implemented journey found in analyzed NearFix flows | Excluded; operational reconciliation authority still needs definition |

RescueLink LK screens, humanitarian donations, shelters, SOS and related flows are excluded even though present in the same target tree. NearFix emergencyPause is provider availability and must not be interpreted as a RescueLink emergency feature.

## 12. Frontend-only functionalities

The following need no dedicated backend endpoint or table: route transitions/back/Done; local unsent booking edits; category/service selection state; dialogs, tabs and calendar week navigation; loading indicators; validation hints and password visibility; language selection and bundled translation rendering; currency/date/time-ago formatting; icon/avatar fallback selection; theme, map painters, waves and tap spotlight; opening authorized Maps/tel links; scrolling chat to bottom; profile share/copy UI; transport-fee preview using already-loaded settings.

Filtering/sorting already-loaded records can remain local, while authoritative paginated datasets use list query parameters. Bill export, if approved, can be implemented locally from authoritative invoice data. Device GPS permission/acquisition is client work; resolving coverage/distance for pricing is a backend trust requirement. Persisted settings, payment facts and messages are not frontend-only merely because their current demo storage is local.

## 13. Open questions and decisions requiring confirmation

| ID | Decision | Proposed starting point / impact |
|---|---|---|
| D01 | Identity provider, enrollment and user-to-provider mapping? | One trusted subject mapping; choose external issuer or application identity. Blocks private APIs and account settings. |
| D02 | How does provider preview become reachable in main app? | Role-aware frontend navigation after authentication; no fabricated role-switch API. |
| D03 | Are disconnected quotation and start/finish flows launch scope? | Required decisions before live payment/completion; implement explicit customer approval and provider work reporting if selected. |
| D04 | What event defines completed: provider finish or customer acknowledgment? | Proposed customer acknowledgment finalizes completed; provider finish separate. Affects commission timing. |
| D05 | Who sets provider verification and initial labor prices? | Trusted provisioning/operational process; no provider self-verification, no inferred admin portal. |
| D06 | Service/category normalization, experience fields and duplicate bios? | Canonical catalog, one bio; public experience band display. Existing names/IDs vary across fixtures. |
| D07 | Area names versus radius, radius center, road versus straight-line distance? | Resolve named areas/center before authoritative distance estimates. No base-location capture exists in provider settings. |
| D08 | Provider concurrency/capacity and service duration/slots? | Single-provider slot conflict rule proposed; UI time labels alone do not define capacity. |
| D09 | Vacation with no dates and emergency pause semantics? | Block new requests while paused; do not cancel existing jobs automatically. Confirm vacation scope. |
| D10 | Does decline terminate directed booking or permit re-request/reassignment? | Proposed cancelled projection with provider reason; no automatic dispatch. |
| D11 | Cancellation during work, cancellation fees, paid cancellations/refunds? | No invented fees/refund success; specify policy and reconciliation before live paid cancellation. |
| D12 | Zero/blank quote amounts, Custom Item classification and custom-only estimates? | Reject blank payable lines; allow zero only if explicitly approved; require labor/material/parts classification; return unpriced custom labor rather than misleading total. |
| D13 | Gateway/card/wallet availability and cash confirmation authority? | Tokenized/hosted checkout and verified callback; cash attestation policy explicit. Current UI is entirely simulated. |
| D14 | When is invoice issued and can it be revised? | After approved quote/work-finish; immutable snapshots. Export can be frontend-only. |
| D15 | Travel/inspection commission eligibility, rounding, later refunds? | Keep item categories explicit. Only eligible labor per stated tiers; confirm treatment of nonlabor fees and adjustment policy. |
| D16 | Commission collection verifier, evidence and allocation order? | Trusted reconciliation; oldest outstanding first proposed. Provider submission never instantly collected. |
| D17 | Public phone/PII visibility and post-cancellation access? | Public profile minimal; booking address/contact only authorized participants and allowed lifecycle states. |
| D18 | Provider notification conversation without booking; retention? | Initial implementation booking-scoped; pre-booking contact requires separate confirmed scope. |
| D19 | Review write launch scope, integer versus half-star ratings, positive-review threshold? | Read model now; write conditional; integer 1–5 proposed; do not invent positive-percent denominator/threshold. |
| D20 | Date period semantics and upcoming predicates? | Asia/Colombo; define week start and whether provider upcoming includes pending as code currently does. Do summaries share selected filter or stay all-time? |
| D21 | Supported locales and push delivery? | English/Tamil UI available; Sinhala incomplete. Push/device-token workflow separate from inbox. |

No answer to these questions was assumed to have been supplied. Defaults marked “proposed” are reviewable designs, not approved product policy. Foundational read/catalog/settings work can proceed while dependent commercial decisions are resolved.

## 14. Backend acceptance and testing checklist

**Not executed:** the following are acceptance criteria for future backend implementation, not test results. Existing target source contains Flutter widget tests for booking/discovery/payment/provider flows and `test/unit/olympus_commission_calculator_test.dart`. Its cases include 0/negative, 5k/10k/15k/50k/60k/100k labor and materials exclusion (lines 7–85). Existing test files or `test_results.txt` are not evidence of a test run during this analysis.

### Repository/contract and security

- [ ] Integration targets agreed branch/DTO contract, not `main` fixture assumptions; all endpoints documented as implemented only after actual delivery.
- [ ] Missing/expired/wrong-issuer/wrong-audience tokens fail; customer cannot grant provider role or modify verification/owner IDs.
- [ ] Cross-customer/provider booking, quote, invoice, messages, notifications, settings and finance reads/writes fail even with guessed valid IDs.
- [ ] Unauthorized response payloads omit contact/address/coordinates, not merely hide UI controls.
- [ ] Invalid dates/enums/nonfinite money/oversized text/unknown services fail field validation; no fabricated fallback records.
- [ ] Avatar oversized/mislabeled/executable files fail; metadata removed; another user's object cannot be attached/deleted.
- [ ] Database/gateway/token secrets never appear in app assets, errors, telemetry, reports or source-controlled configuration.

### Discovery, settings and booking

- [ ] Catalog and provider offerings reconcile customer/provider names and IDs; unknown provider returns 404.
- [ ] ≤5 km, top-rated and available-now filters operate on consistent server values; unresolved location does not fabricate distance.
- [ ] Fee tests cover free, fixed, base+distance×rate; multi-service booking charges travel once; changing fees does not alter old approved invoices.
- [ ] Coverage, 1–30 km radius, distinct weekdays, end>start, vacation pair/order and emergency pause are enforced server-side.
- [ ] Invalid/unavailable/past/conflicting slot is rejected; simultaneous acceptance/reservation cannot overbook chosen capacity.
- [ ] Same Idempotency-Key and same body create one booking; changed body with same key fails; stale If-Match fails.
- [ ] Customer and assigned provider see the same booking; no fixture-based request inbox or global provider counts.
- [ ] Customer pending/active and provider active/today/upcoming/history predicates match agreed semantics, including midnight and week/month boundaries in Asia/Colombo.
- [ ] Accept does not approve quote or finish work; decline/cancel updates only the intended ID and writes actor/time/reason.

### Quotes, work, completion and payments

- [ ] Conditional flows implemented only after D03/D04 decisions; unreachable helpers are not treated as complete UI.
- [ ] Quote total is server-summed; materials/parts separately typed; customer can approve only latest assigned quote; conflicting/repeated decisions handled safely.
- [ ] New booking starts unapproved/unfinished/unpaid; forbidden state transitions fail regardless of submitted flags.
- [ ] Provider finish/customer acknowledgment are distinct; completion notes persist; completion never infers paid from card/wallet selection.
- [ ] Invoice reads have no state-changing side effects; immutable line items and unique bill reference survive reload.
- [ ] Online callbacks verify signature, amount, currency and reference; duplicate/out-of-order callbacks do not double-charge or double-record.
- [ ] Cash recording follows chosen authority and full-balance policy; cannot convert unpaid online method into paid without evidence.
- [ ] Payment, completion and commission events are independently retryable; production never treats simulated receipts as real.
- [ ] Cancellation preserves invoice/payment evidence; refund display is truthful and cannot be client-asserted.

### Financial invariants

- [ ] Commission for eligible labor 0, 5,000, 10,000, 15,000, 50,000, 60,000 and 100,000 is respectively 0, 500, 1,000, 1,750, 7,000, 9,000 and 17,000 LKR.
- [ ] Boundary decimals around 10,000 and 50,000 use agreed rounding; negative/nonfinite backend amounts rejected (calculator's negative-to-zero UI behavior is not financial input validation).
- [ ] Adding separately itemized materials or replacement parts leaves commission unchanged.
- [ ] Completed-unpaid and paid-uncompleted jobs do not assess commission; transition to completed+paid assesses exactly once regardless of event order.
- [ ] Commission is per job: two 10,000 labor jobs assess 2,000 total, not the 2,500 resulting from treating 20,000 as one job.
- [ ] Pending settlement submission does not change collected/outstanding; verified 500 allocation against 1,750 assessment yields 1,250 outstanding.
- [ ] Negative/zero/over-outstanding settlement, duplicate receipt and cross-provider allocations fail atomically, including concurrent submissions.
- [ ] Collected + outstanding = assessed for non-reversed records; all earnings screens/dashboard agree with the canonical booking/invoice ledger.
- [ ] No RescueLink job or donation can be assessed; no subscription/listing/sponsorship revenue is introduced.

### Messaging, notifications, reviews and UX integration

- [ ] Customer and provider observe one ordered durable conversation; duplicate message retry creates one message/notification.
- [ ] Inbox/read state and the two preferences survive sessions and are recipient-scoped; failed delivery cannot duplicate booking/payment operations.
- [ ] Review lists, counts, averages and star filters share one dataset with stable pagination; verified badge tied to actual completed job.
- [ ] Review write and attachments stay unavailable unless separately confirmed; no invented endpoint required for placeholder buttons.
- [ ] Frontend removes unknown-ID fallback records and fake payment/settlement successes when integrating; empty/error/loading states reflect API responses.
- [ ] Test execution commands/results and environment are recorded at implementation time; this source analysis claims no successful runtime testing.
