# Ventour – Product Requirements (MVP)

## 1. Summary

Ventour lets anyone find sports tournaments near them or in any city or state, register (free or paid), and lets anyone host and run a tournament end to end. The MVP covers **badminton tournaments in Pune**. The data model treats a tournament as one type of "event" so other event types can be added later without a rebuild.

**Problem.** Local tournaments are announced through WhatsApp groups, posters and Instagram. Players miss them; organizers collect fees by UPI screenshot and track entries in spreadsheets.

**Solution.** One place to discover, register, pay and follow tournaments, plus a simple host console to publish, collect fees, manage entries and post fixtures and results.

## 2. Users and roles

One account can act as a player and a host.

| Role | Who | What they do |
| --- | --- | --- |
| Player / registrant | Anyone with an account | Browse, register themselves or someone else, pay, track entries |
| Host | Anyone: individual players, clubs, academies, colleges, venue owners. Owning the venue is not required. | Create and publish tournaments, manage entries, post updates, fixtures and results, receive payouts |
| Admin | Ventour team | Verify host KYC, moderate listings, handle reports, refunds and payouts, change settings |

Spectators/followers, co-hosts and staff roles are **out of MVP scope**.

## 3. MVP features

### 3.1 Accounts and profiles
- Phone number + OTP login (no passwords, no email required).
- Profile: full name, date of birth, gender, city, state.
- **Saved players:** a user can save other people (child, friend, partner) with name, date of birth, gender and optional phone, to register them later. The user's own profile is their default player.

### 3.2 Discovery
- Home shows upcoming tournaments **near the user** by default (GPS, or a city the user picks).
- Location scope: nearby (radius 5 / 10 / 25 / 50 km), a chosen city, a chosen state, or all.
- Filters: date range, entry fee (free / paid / max fee), event type (singles, doubles, mixed), age group, skill level, registration status (open, closing soon, full).
- Sort: nearest, starting soonest, newest.
- Search by tournament name, host name or venue.
- **All tournaments are always shown.** Nothing is hidden based on the viewer's own profile (people search for their children or friends).
- Tournament page with banner, host, venue on a map, dates, categories with fee, slots left and rules, refund policy, contact, share link.
- Share links open the tournament on the website, or in the app if installed.

### 3.3 Hosting
- Anyone can become a host by creating a host profile (display name, short bio, contact phone).
- Hosts book venues themselves outside Ventour; the app records the venue name, address and map location only.
- Create tournament wizard: basics, venue and dates, categories, registration and refund policy, prizes and contact, review and publish. Drafts are saved.
- A tournament has one or more **categories**. Each category = event type + age group (+ skill level) with its own fee (or free) and slot limit. See `BUSINESS_RULES.md` §5.
- **No approval step.** Category rules are shown clearly; entries are confirmed on payment or immediately if free.
- A host must complete **KYC** (PAN + bank account) before publishing a tournament that has any paid category. Free-only tournaments need phone verification only.
- After publishing, hosts can edit details (registrants are notified of changes), close registration early, extend the deadline, postpone (new dates) or cancel (full refunds).

### 3.4 Registration
- Pick a category → choose **who is playing** (myself, a saved player, or add a new player) → for doubles, add the partner → review → pay (or confirm if free).
- **Doubles:** one registrant registers the pair and pays **one fee per pair**. The partner gets an SMS with the entry details.
- No automatic eligibility check. The category's rules are displayed on the review screen.
- If slots are full, the entry joins the **waitlist** (if the host enabled it).
- **My Tournaments:** upcoming and past entries with status, receipt, venue directions, fixtures/results and a withdraw button (the app states clearly whether a refund applies under the host's refund preset before the player confirms).

### 3.5 Payments (test mode until launch)
- In-app checkout via Razorpay (UPI, cards, net banking, wallets).
- Players pay exactly the host's entry fee. No convenience fee.
- Ventour holds funds and pays hosts after the event, minus commission (5%, minimum ₹15 per paid entry). See `BUSINESS_RULES.md`.
- Automatic refunds on host cancellation or host removal of an entry; player withdrawals follow the host's refund preset.

### 3.6 Running the tournament (host console, in the app)
- Entries list per category with search and status filter; remove an entry (full refund, reason required).
- Export entries to CSV.
- Announcements to all registrants (push + SMS).
- Upload fixtures and results as images or PDF per category (auto-brackets are phase 2).
- Earnings view: fees collected, refunds, commission, payout status.

### 3.7 Notifications
Push (and SMS for critical items): registration confirmed, moved off waitlist, reminder before match day, tournament details changed, fixtures/results posted, postponed/cancelled, refund processed. Hosts: new registration, category full, payout sent.

### 3.8 Trust and safety
- Phone OTP for everyone; verified-host badge after KYC.
- Report a tournament (fake, misleading, unsafe) → admin queue.
- Refund policy shown before payment.
- Funds held until after the event – the main protection for players, since anyone can host.

### 3.9 Website (Next.js)
- Public tournament pages (shareable, indexed by search engines) with "Open in app" / store links.
- Browse/search tournaments.
- Legal pages: Terms of Use, Privacy Policy, Host Terms, Refund & Cancellation Policy, Community Guidelines, Grievance Officer contact.

### 3.10 Admin panel (web)
- Host KYC review queue.
- Tournament moderation (unpublish with reason).
- Reports queue.
- Registration, payment and refund lookup; manual refund.
- Payout list: hold, release, mark paid.
- Settings: commission rate, minimum, launch offer end date, payout delay, slot hold minutes.

## 4. Out of scope for MVP (phase 2+)

Venue/court booking · auto-generated brackets and live scoring · QR check-in · reviews and ratings · follow hosts · map view · WhatsApp messaging · co-hosts/staff · custom registration questions · early-bird pricing and coupons · team sports registration (squads) · in-app chat · player stats and rankings · other sports and general events · automatic eligibility checks · parental consent flow · Hindi/Marathi languages.

## 5. Success metrics

- Tournaments published per month in Pune
- Registrations per tournament and slot fill rate
- Tournament page → registration conversion
- Gross entry fees processed and commission earned
- Repeat hosts (2+ tournaments) and repeat players
- Refund and report rate

## 6. Platforms

Android and iOS from one React Native (Expo) codebase, plus the Next.js website and admin panel. Host features live in the mobile app in the MVP.
