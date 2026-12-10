# Milestones

Build in this order. Each milestone ends with one pull request (or a few clearly named ones), reviewed against its **acceptance criteria** before merge. Screen IDs (A1, B5…) refer to `SCREENS.md`; rule sections (§) to `BUSINESS_RULES.md`.

Every milestone also has to meet the **definition of done** in `AGENTS.md` §5.

| # | Milestone | Main outcome |
| --- | --- | --- |
| M0 | Foundations | Monorepo, CI, Supabase schema, seed data, empty apps running |
| M1 | Auth & profiles | Phone OTP login, profile setup, saved players |
| M2 | Hosting: create & publish | Host profile, create wizard, drafts, publish (free events) |
| M3 | Discovery | Home, filters, location, search, tournament page |
| M4 | Registration (free + holds + waitlist) | Who's playing, doubles, slots, waitlist, My Tournaments |
| M5 | Payments, refunds, KYC, payouts | Razorpay test mode end to end |
| M6 | Host console | Entries, remove, CSV, announcements, fixtures, edit/postpone/cancel |
| M7 | Notifications | Push + SMS + inbox |
| M8 | Website, legal pages & admin | Public pages, deep links, admin panel |
| M9 | Hardening & beta | QA, performance, store test builds, Pune beta |

---

## M0 – Foundations

**Scope**
- pnpm + Turborepo monorepo with `apps/mobile` (Expo, Expo Router, TypeScript), `apps/web` (Next.js), `packages/shared`.
- ESLint, Prettier, `tsconfig` strict, shared configs.
- GitHub Actions CI: install, lint, typecheck, test on every PR.
- Supabase local setup; apply `0001_init.sql`; `supabase/seed.sql` with Pune demo data (`DATA_MODEL.md` §6); storage buckets (`DATA_MODEL.md` §5).
- Generated DB types into `packages/shared/src/types/db.ts` (script `pnpm db:types`).
- `packages/shared`: money formatting (paise → "₹14,400", "₹22.50"), IST date formatting, and **business-rule functions with unit tests**: `calculateCommission`, `refundDecision`, `canTransition` (status machine), `slotsTaken`, `payoutScheduleDate`, `categoryLabel`.
- `.env.example`, README setup steps, `DECISIONS.md` entries for UI library and analytics choice.

**Out of scope**: any real screens beyond a placeholder home.

**Acceptance criteria**
- [ ] `pnpm install && pnpm dev` starts the Expo app and the Next.js app
- [ ] `supabase db reset` runs migration + seed with no errors
- [ ] CI passes on the PR
- [ ] Rule functions match every example in `BUSINESS_RULES.md` §3 and §7 (tests prove it), including ₹10 entry → ₹10 commission, ₹200 → ₹15, ₹450 → ₹22.50, ₹1,000 → ₹50, launch offer → 0, free → 0
- [ ] `canTransition` allows exactly the transitions in §4 and rejects all others (tested)
- [ ] `payoutScheduleDate` skips Saturdays and Sundays (tested)
- [ ] `formatMoney(1440000)` → "₹14,400"; `formatMoney(2250)` → "₹22.50"

---

## M1 – Auth & profiles

**Scope**: screens A1–A5, E1–E3; Supabase phone OTP (test numbers in dev); profile creation; automatic `is_self` player kept in sync; saved players CRUD; logout; delete account (soft: anonymise profile, keep financial records).

**Out of scope**: hosting, notifications.

**Acceptance criteria**
- [ ] New user: phone → OTP → profile setup → lands on Home placeholder
- [ ] Returning user skips profile setup; session persists after app restart
- [ ] Profile save creates exactly one `is_self` player; editing the profile updates it
- [ ] Saved players: add, edit, delete; phone required only when flagged as partner-capable; cannot delete a player with active entries (show reason)
- [ ] Location permission flow works both ways (allow → GPS; deny → city picker defaulting to Pune)
- [ ] RLS: a user cannot read or edit another user's profile or players (tested with two accounts)
- [ ] Validation errors shown inline (invalid phone, future date of birth, empty name)

---

## M2 – Hosting: create & publish

**Scope**: F1, F2, F3 (all steps), Review & publish; venue search with Google Places and reuse of past venues; banner and rules PDF upload; drafts with autosave; publishing rules (§8). Free events can be published in this milestone; publishing a paid event shows "Verify your account to publish paid tournaments" (KYC itself is M5).

**Out of scope**: managing entries, edit after publish, postpone/cancel (M6).

**Acceptance criteria**
- [ ] User can create a host profile; dashboard shows Drafts / Live / Past
- [ ] Wizard saves a draft at each step; closing and reopening resumes the draft
- [ ] Categories: add, edit, duplicate, delete, reorder; labels follow §5 naming ("Girls' Singles · U-13", "Mixed Doubles · 35+")
- [ ] Doubles categories show the fee as "per pair"
- [ ] Publish is blocked with a clear reason when: no category, no venue, invalid dates (§8), or any paid category without verified KYC
- [ ] Published event gets a unique `slug`, `published_at`, and appears to other users; drafts are invisible to others (RLS tested)
- [ ] Uploaded files go to the correct bucket/folder and respect size and type limits
- [ ] Publishing goes through the `publish-event` Edge Function; a new migration adds a trigger so hosts cannot change `events.status` (or `published_at`, `cancelled_at`, `postponed_at`) directly from the app – status changes only via Edge Functions or admins (tested)

---

## M3 – Discovery

**Scope**: B1–B5; `search_events` SQL function (distance from a point, radius, city, state, filters, sort, pagination); share link (web URL placeholder until M8).

**Out of scope**: map view, follow hosts, recommendations.

**Acceptance criteria**
- [ ] Home lists published/postponed upcoming events sorted by distance from the user's location (or chosen city centre)
- [ ] Radius, city, state and All India scopes all work
- [ ] Filters and sort work in combination; Reset clears them
- [ ] **No result is hidden based on the viewer's own age or gender** (tested: a 35-year-old male user sees Girls' U-13 categories)
- [ ] Search matches tournament title, host name and venue name
- [ ] Tournament page shows everything in B5, including slots left per category, refund policy text for the chosen preset, and postponed/cancelled banners
- [ ] Status badges correct: Open, Closing soon (< 48 h to close), Full, Postponed, Cancelled, Registration not open yet, Closed
- [ ] List of 100+ seeded events scrolls smoothly; query returns in < 500 ms locally

---

## M4 – Registration (free, holds, waitlist)

**Scope**: C1–C3, C5 for **free** categories and the full slot/hold/waitlist logic for paid ones (payment itself stubbed until M5); `register_entry` atomic SQL function; `create-registration` and `withdraw-registration` Edge Functions; `expire-holds` cron; D1–D2; doubles with partner SMS (log only until M7); change partner.

**Out of scope**: real payments (M5), notifications delivery (M7).

**Acceptance criteria**
- [ ] Register for myself, a saved player, or a new player; new players can be saved
- [ ] Doubles: one registrant, one entry per pair, partner phone required; past partners listed first
- [ ] Free category → `confirmed` immediately
- [ ] Paid category → `payment_pending` with `hold_expires_at`; hold timer visible; expired holds become `expired` and free the slot (cron)
- [ ] Full category with waitlist → `waitlisted` with correct position; without waitlist → "Category full"
- [ ] Waitlist promotion follows §6 (free → confirmed; paid → payment_pending with 12 h offer); none after registration closes
- [ ] Concurrency: 20 simultaneous attempts for the last 2 slots produce exactly 2 active entries (test script included)
- [ ] Same player cannot hold two active entries in one category (doubles: both players checked)
- [ ] Withdraw: from waitlisted/payment_pending allowed with no money; from confirmed the sheet states the refund outcome per preset (§7) – actual refund call stubbed
- [ ] Change partner allowed until registration closes
- [ ] My Tournaments shows correct status chips and detail screen per D1–D2
- [ ] All status changes go through `canTransition`

---

## M5 – Payments, refunds, KYC, payouts (test mode)

**Scope**: C4; `create-payment-order`, `razorpay-webhook`, refunds in `withdraw-registration`; KYC (F4) with `host-kyc-submit` (Razorpay linked account + bank validation in test mode); commission recorded on confirmation; `complete-events` and `schedule-payouts` crons; host Money tab basics; payout statement.

**Out of scope**: live keys, GST invoices.

**Acceptance criteria**
- [ ] Player pays exactly the category fee; order amount equals `fee_paise` (tested)
- [ ] Webhook verifies signature, is idempotent (replaying the same event changes nothing), confirms the registration and stores `commission_paise` from `calculateCommission`
- [ ] Payment failure/cancel returns to Review with retry while the hold is valid
- [ ] Withdrawal refunds follow §7 exactly for all three presets (test matrix)
- [ ] Refund rows track `pending → processed/failed` from webhooks; no commission kept on refunded entries
- [ ] Publishing a paid event works only with `kyc_status = verified`; host cannot change KYC fields directly (tested)
- [ ] Only `pan_last4`/`bank_last4` and gateway ids are stored
- [ ] Completed event creates one payout: gross, commission, net match §10 (tested with refunds mixed in); `scheduled_for` = end date + 3 working days; open report → `on_hold`
- [ ] Launch offer setting makes commission 0 for events published on/before the date
- [ ] Everything works with Razorpay **test** keys only; no live keys anywhere

---

## M6 – Host console

**Scope**: F5 (Entries, Updates, Fixtures & results, Money), F6; `host_event_entries` usage; remove entry; CSV export; edit after publish with change notifications (queued for M7); close registration early; extend deadline; postpone (§9) and cancel with refunds.

**Acceptance criteria**
- [ ] Entries per category with search and status filter; data comes from `host_event_entries()` only
- [ ] Remove entry requires a reason, refunds in full, sets `removed_by_host`, triggers waitlist promotion
- [ ] CSV export includes category, player(s), gender, age, registrant phone, status, fee
- [ ] Announcements saved and listed on the tournament page
- [ ] Fixtures/results upload per category; visible to players on B5 and D2
- [ ] Edit rules from §8 enforced (no fee/type change on categories with entries; cannot delete a category with entries)
- [ ] Postpone sets new dates, opens the 48 h refund window, reverts to `published` afterwards
- [ ] Cancel refunds every paid entry in full and sets all active entries to `cancelled`
- [ ] Destructive actions require typing the tournament name

---

## M7 – Notifications

**Scope**: Expo push token registration; `send-notification` with templates; SMS adapter (provider sandbox) for OTP-independent messages; notifications inbox (E4); triggers for every event listed in `PRD.md` §3.7; reminder 24 h before `starts_at`.

**Acceptance criteria**
- [ ] Each trigger in PRD §3.7 sends a push and creates an inbox item; tapping opens the right screen
- [ ] SMS sent for: registration confirmed, partner added, waitlist offer, postponed, cancelled, refund processed
- [ ] Duplicate sends prevented (idempotency key per notification)
- [ ] Users can turn off non-critical push in Account settings
- [ ] Message templates live in one file and use correct ₹ and IST formatting

---

## M8 – Website, legal pages & admin

**Scope**: Next.js public pages (G), SEO metadata and share images, universal/app links (`ARCHITECTURE.md` §8); legal pages with placeholder text marked "Draft – pending legal review"; admin panel (H) protected by `is_admin`.

**Acceptance criteria**
- [ ] `/t/<slug>` renders server-side with title, description and share image; opens the app when installed
- [ ] Browse page with city and filters; host page lists upcoming events
- [ ] All legal pages exist and are linked from the app (A1, E1) and website footer
- [ ] Admin: KYC approve/reject, unpublish, reports resolve/dismiss, manual refund, payout hold/release/mark paid, settings editor with validation
- [ ] Non-admins get 403 on every `/admin` route and admin-only API (tested)

---

## M9 – Hardening & beta

**Scope**: end-to-end tests of the main flows (Maestro or Detox), accessibility pass (font scaling, contrast, labels), performance (cold start, list scrolling), Sentry wired, analytics events from `ARCHITECTURE.md` §7, EAS builds for Play Store internal testing and TestFlight, beta with Pune hosts.

**Acceptance criteria**
- [ ] E2E tests cover: sign up → register free; register paid (test card/UPI) → withdraw with refund; host create → publish → remove entry → cancel
- [ ] No crash in a 30-minute exploratory session on a low-end Android device
- [ ] All analytics events fire with correct properties
- [ ] Internal testing builds available on Android and iOS
- [ ] Launch checklist in `DECISIONS.md` lists what remains for go-live: business registration, live gateway keys, final refund/payout terms, legal review, SMS DLT registration, domain
