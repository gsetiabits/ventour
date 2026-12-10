# Devin prompts

Copy one prompt per session into Devin. Run them **in order**, and only start the next milestone after the previous PR is reviewed and merged. Each prompt is self-contained; Devin reads the repo docs for detail.

---

## Setup (do once, before M0)

1. Create an empty GitHub repo named `ventour` (private).
2. Copy this docs pack into it (`README.md`, `AGENTS.md`, `docs/`, `supabase/`) and push to `main`.
3. Connect the repo to Devin.
4. In Devin's Knowledge (or equivalent setting), add this note so it applies to every session:

```
Project: Ventour (repo: ventour). Before any task, read AGENTS.md and follow it strictly.
Product, rules and acceptance criteria are in docs/. Never change business rules in
docs/BUSINESS_RULES.md without asking. Payments are Razorpay TEST mode only.
One milestone per PR; tick the milestone's acceptance checklist in the PR description.
```

---

## Prompt template (for any extra task)

```
Task: <one sentence>

Read first: AGENTS.md, docs/PRD.md, docs/BUSINESS_RULES.md, and <specific docs/sections>.

Scope:
- <bullet>
- <bullet>

Out of scope:
- <bullet>

Acceptance criteria:
- [ ] <bullet>
- [ ] <bullet>

Deliver: one PR on branch <branch-name> following AGENTS.md §6, with the checklist
ticked, screenshots, and any assumptions or questions listed. If anything in the docs
is unclear or contradictory, ask me before building.
```

---

## M0 – Foundations

```
Milestone M0 – Foundations for Ventour.

Read first: AGENTS.md, README.md, docs/ARCHITECTURE.md (all), docs/DATA_MODEL.md (all),
docs/BUSINESS_RULES.md (all), and the M0 section of docs/MILESTONES.md.

Build exactly the M0 scope in docs/MILESTONES.md:
- pnpm + Turborepo monorepo: apps/mobile (Expo + Expo Router + TypeScript strict),
  apps/web (Next.js App Router), packages/shared.
- Lint, format, typecheck, test scripts at the root; GitHub Actions CI running them on PRs.
- Supabase local project using the existing supabase/migrations/0001_init.sql (do not edit it;
  add new migrations if needed), storage buckets from DATA_MODEL.md §5, and supabase/seed.sql
  with the Pune demo data described in DATA_MODEL.md §6.
- Generated DB types into packages/shared/src/types/db.ts with a `pnpm db:types` script.
- packages/shared: formatMoney, IST date helpers, and these rule functions with full unit tests:
  calculateCommission, refundDecision, canTransition, slotsTaken, payoutScheduleDate,
  categoryLabel – exactly as specified in docs/BUSINESS_RULES.md.
- .env.example and README setup steps.
- Choose the UI library (React Native Paper or Tamagui) and analytics tool (Firebase Analytics
  or PostHog); record both choices with one-line reasons in docs/DECISIONS.md.

Out of scope: real app screens (a placeholder home screen is enough).

Deliver one PR on branch m0-foundations following AGENTS.md §6, with the M0 acceptance
checklist from docs/MILESTONES.md copied into the description and ticked. Include the test
output for the rule functions.
```

---

## M1 – Auth & profiles

```
Milestone M1 – Auth & profiles.

Read first: AGENTS.md, docs/PRD.md §3.1, docs/SCREENS.md sections A and E (E1–E3),
docs/DATA_MODEL.md (profiles, players, RLS), and the M1 section of docs/MILESTONES.md.

Build the M1 scope: phone OTP login with Supabase Auth (use Supabase test phone numbers in dev),
screens A1–A5 and E1–E3, automatic is_self player kept in sync with the profile, saved players
CRUD, logout, and soft account deletion (anonymise profile, keep financial records).

Rules to respect: users can register other people later, so saved players must support name,
date of birth, gender, optional phone and relation. Do not add email or password login.

Out of scope: hosting, notifications, registration.

Deliver one PR on branch m1-auth-profiles following AGENTS.md §6 with the M1 acceptance
checklist ticked, screenshots of every screen (including empty and error states), and the
RLS test showing one user cannot read another user's profile or players.
```

---

## M2 – Hosting: create & publish

```
Milestone M2 – Hosting: create and publish tournaments.

Read first: AGENTS.md, docs/PRD.md §3.3, docs/BUSINESS_RULES.md §5 and §8,
docs/SCREENS.md F1–F3, docs/DATA_MODEL.md (hosts, venues, events, categories, storage),
and the M2 section of docs/MILESTONES.md.

Build the M2 scope: become a host, host dashboard, the 6-step create wizard with autosaved
drafts, Google Places venue search and reuse of past venues, banner and rules PDF upload,
categories (add, edit, duplicate, delete, reorder) with labels per BUSINESS_RULES.md §5,
and publishing with all checks in §8.

Important: anyone can host and hosts book venues outside the app – there is no venue booking.
There is no approval step and no eligibility enforcement; category rules are display-only.
Publishing a paid tournament must be blocked until KYC is verified (KYC itself comes in M5);
free tournaments can be published now.

Out of scope: editing after publish, entries management, postpone/cancel, KYC flow.

Deliver one PR on branch m2-hosting following AGENTS.md §6 with the M2 acceptance checklist
ticked and screenshots of every wizard step, the review screen and each publish-blocked message.
```

---

## M3 – Discovery

```
Milestone M3 – Discovery.

Read first: AGENTS.md, docs/PRD.md §3.2, docs/SCREENS.md B1–B5,
docs/BUSINESS_RULES.md §5–§8 (for slots and status badges), docs/DATA_MODEL.md (events,
categories, venues), and the M3 section of docs/MILESTONES.md.

Build the M3 scope: Home, Filters, Location sheet, Search and Tournament detail, backed by a new
`search_events` SQL function (new migration) supporting distance from a point, radius, city,
state, All India, filters, sort and pagination.

Critical rule: search and browsing must show ALL tournaments and categories. Never filter or hide
anything based on the viewer's own age, gender or profile – people search for their children and
friends. Add a test proving a 35-year-old male user sees Girls' U-13 categories.

Out of scope: map view, follow hosts, registration (M4).

Deliver one PR on branch m3-discovery following AGENTS.md §6 with the M3 acceptance checklist
ticked, screenshots of each screen and state, and query timing for 100+ seeded events.
```

---

## M4 – Registration

```
Milestone M4 – Registration (free entries, slot holds, waitlist, My Tournaments).

Read first: AGENTS.md, docs/PRD.md §3.4, docs/BUSINESS_RULES.md §2, §4, §6, §7, §11,
docs/SCREENS.md C1–C3, C5, D1–D2, docs/DATA_MODEL.md (registrations, players), and the M4
section of docs/MILESTONES.md.

Build the M4 scope: "Who's playing?" (myself / saved player / new player), doubles with one
registrant and one entry per pair, review screen, free confirmation, the atomic `register_entry`
SQL function, `create-registration` and `withdraw-registration` Edge Functions, `expire-holds`
cron with waitlist promotion, change partner, and My Tournaments list + detail.

Rules: players pay exactly the category fee (no extras); no host approval; no automatic
eligibility check (show the category rules as text only). All status changes must go through
canTransition from packages/shared. Paid entries create payment_pending holds now; the actual
payment and refund calls are stubbed behind an interface and implemented in M5. Partner SMS is
logged only (sent in M7).

Out of scope: real payments and refunds, notification delivery.

Deliver one PR on branch m4-registration following AGENTS.md §6 with the M4 acceptance checklist
ticked, screenshots, and the concurrency test script and its output (20 attempts for 2 slots).
```

---

## M5 – Payments, refunds, KYC, payouts

```
Milestone M5 – Payments, refunds, KYC and payouts in Razorpay TEST mode.

Read first: AGENTS.md, docs/PRD.md §3.5, docs/BUSINESS_RULES.md §1–§3, §7, §10 (all money
rules), docs/ARCHITECTURE.md §4, docs/SCREENS.md C4, F4 and F5 (Money tab),
docs/DATA_MODEL.md (payments, refunds, payouts, hosts), and the M5 section of docs/MILESTONES.md.

Build the M5 scope: Razorpay checkout, `create-payment-order`, `razorpay-webhook` (signature
verification, idempotent), refunds wired into withdrawals, host KYC with `host-kyc-submit`
(Razorpay linked account + bank validation, test mode), commission recorded on confirmation using
calculateCommission and app_settings, `complete-events` and `schedule-payouts` crons, payout
statement on the host Money tab.

Money rules (do not change): the player pays exactly fee_paise; commission = 5% with ₹15 minimum,
never above the fee, 0 for free entries and during the launch offer; commission comes out of the
host payout only; gateway charges are Ventour's cost; no commission on refunded entries; refunds
are 100% or 0% per the preset table; payout = 3 working days after the event ends, on hold if a
report is open. Store only PAN/bank last 4 digits and gateway ids. TEST keys only.

Deliver one PR on branch m5-payments following AGENTS.md §6 with the M5 acceptance checklist
ticked, the refund test matrix for all three presets, a webhook replay test, and a payout
calculation test that mixes paid, free and refunded entries.
```

---

## M6 – Host console

```
Milestone M6 – Host console.

Read first: AGENTS.md, docs/PRD.md §3.6, docs/BUSINESS_RULES.md §6–§9, §12,
docs/SCREENS.md F5–F6, docs/DATA_MODEL.md (host_event_entries, announcements, fixtures), and the
M6 section of docs/MILESTONES.md.

Build the M6 scope: Manage tournament with Entries (via host_event_entries only), remove entry
with reason and full refund, CSV export, Updates (announcements), Fixtures & results uploads,
Money tab, edit after publish with the restrictions in §8, close registration early, extend
deadline, postpone (§9) and cancel with full refunds. Destructive actions require typing the
tournament name. Queue change notifications for M7.

Out of scope: auto-brackets, live scoring, QR check-in, co-hosts.

Deliver one PR on branch m6-host-console following AGENTS.md §6 with the M6 acceptance checklist
ticked, screenshots, and tests for remove-entry refunds, postpone window and cancel refunds.
```

---

## M7 – Notifications

```
Milestone M7 – Notifications.

Read first: AGENTS.md, docs/PRD.md §3.7, docs/ARCHITECTURE.md §2 and §4 (send-notification),
docs/SCREENS.md E4, and the M7 section of docs/MILESTONES.md.

Build the M7 scope: Expo push token registration, `send-notification` Edge Function with all
templates in one file, SMS adapter using the provider's sandbox, notifications inbox, every
trigger in PRD §3.7 (including the partner SMS from M4 and queued change notifications from M6),
the 24-hour match reminder, idempotency keys, and a setting to turn off non-critical push.

Out of scope: WhatsApp messaging, email.

Deliver one PR on branch m7-notifications following AGENTS.md §6 with the M7 acceptance checklist
ticked and a table listing each trigger, its channel(s) and a screenshot or log proving it fired.
```

---

## M8 – Website, legal pages & admin

```
Milestone M8 – Website, legal pages and admin panel.

Read first: AGENTS.md, docs/PRD.md §3.9–§3.10, docs/SCREENS.md G and H,
docs/ARCHITECTURE.md §8, and the M8 section of docs/MILESTONES.md.

Build the M8 scope: Next.js public browse page, server-rendered tournament pages at /t/<slug>
with SEO metadata and share images, host pages, universal/app links that open the app when
installed, legal pages with placeholder text clearly marked "Draft – pending legal review",
links to them from the app and website footer, and the /admin panel (KYC, tournaments, reports,
registrations & refunds, payouts, settings) restricted to is_admin users.

Out of scope: registering or paying on the website (app only for MVP).

Deliver one PR on branch m8-web-admin following AGENTS.md §6 with the M8 acceptance checklist
ticked, screenshots of each page, and tests proving non-admins get 403 on admin routes and APIs.
```

---

## M9 – Hardening & beta

```
Milestone M9 – Hardening and beta.

Read first: AGENTS.md, docs/ARCHITECTURE.md §7, and the M9 section of docs/MILESTONES.md.

Build the M9 scope: end-to-end tests (Maestro or Detox) for the three flows listed in M9,
accessibility pass, performance improvements, Sentry on mobile/web/Edge Functions, all analytics
events from ARCHITECTURE.md §7, EAS builds for Play Store internal testing and TestFlight, and a
go-live checklist in docs/DECISIONS.md.

Out of scope: switching to live payment keys.

Deliver one PR on branch m9-beta following AGENTS.md §6 with the M9 acceptance checklist ticked,
E2E test results, and links/instructions for the internal test builds.
```

---

## Fix-up prompt (after a review)

```
Review feedback for PR <link> (milestone <M#>). Fix every item below on the same branch,
then reply in the PR with each item and how it was fixed (or why not). Do not add new scope.

<paste the review notes here>
```
