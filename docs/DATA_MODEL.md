# Data Model

The schema lives in [`supabase/migrations/0001_init.sql`](../supabase/migrations/0001_init.sql). This document explains it. If they disagree, raise it – do not silently pick one.

Conventions: `uuid` primary keys · money in integer **paise** · `timestamptz` everywhere (display in IST) · snake_case · every table has RLS enabled.

## 1. Entity overview

```
auth.users 1─1 profiles 1─* players            (people a user can register; one is_self)
                profiles 1─0..1 hosts 1─* events 1─* categories
                                       events *─1 venues
categories 1─* registrations *─1 players (player, partner)
registrations 1─* payments 1─* refunds
events 1─0..1 payouts
events 1─* announcements | fixtures | reports
profiles 1─* device_tokens | notifications
app_settings (key/value config)
```

`events.kind = 'tournament'` and `events.sport = 'badminton'` for the MVP. New event types later add enum values and optional tables; they do not replace `events`.

## 2. Tables

### profiles
The signed-in user. Created right after first OTP login (profile setup screen).
`full_name`, `phone` (unique, E.164 `+91…`), `date_of_birth`, `gender`, `city`, `state`, `avatar_url`, `is_admin`.

### players
People a user can register, **including themselves** (`is_self = true`, created automatically from the profile, kept in sync when the profile changes). Used for registering children, friends and doubles partners.
`owner_id`, `full_name`, `date_of_birth`, `gender`, `phone` (required when used as a doubles partner), `relation`.

### hosts
Host profile for a user (`id` = profile id). Anyone can create one.
`display_name`, `bio`, `contact_phone`, `kyc_status` (`not_started → pending → verified | rejected`), `pan_last4`, `bank_last4`, `gateway_account_id`. **Never store full PAN or bank numbers.** KYC fields are protected by a trigger: only Edge Functions (service role) or admins can change them.

### venues
Where a tournament is played. Hosts book venues outside Ventour; this only records the place.
`name`, `address`, `city`, `state`, `location` (PostGIS point), `google_place_id`.

### events
A tournament. Key fields:
- Display: `title`, `slug` (URL), `description`, `rules_text`, `rules_pdf_url`, `banner_url`, `prize_details`, `contact_phone`, `whatsapp_link`
- Dates: `starts_at`, `ends_at`, `reporting_time` (text, e.g. "7:30 AM"), `registration_opens_at`, `registration_closes_at`
- Policy: `open_to` (`local | city | state | national` – who may join, display only), `refund_preset` (`flexible | standard | strict`)
- Lifecycle: `status` (`draft | published | postponed | cancelled | completed | unpublished`), `published_at`, `postponed_at`, `cancelled_at`, `cancel_reason`, `unpublish_reason`
- Search (denormalised by trigger): `city`, `state`, `location`, `search_tsv`

### categories
One playable bracket inside an event: `event_type`, `age_group`, `skill_level`, `format`, `scoring_note`, `fee_paise` (0 = free), `max_entries`, `waitlist_enabled`, `sort_order`. See `BUSINESS_RULES.md` §5.

### registrations
One entry in a category. For doubles, one row per **pair**.
`registered_by` (who did it and paid), `player_id`, `partner_player_id` (doubles), `status`, `fee_paise` (snapshot), `commission_paise` (set when confirmed), `hold_expires_at`, `waitlist_position`, `removal_reason`, `removal_note`, `confirmed_at`, `withdrawn_at`.
Statuses and transitions: `BUSINESS_RULES.md` §4.

### payments
One gateway order/payment per paid registration attempt. `gateway_order_id`, `gateway_payment_id`, `amount_paise`, `gateway_fee_paise`, `status` (`created | captured | failed | refunded`).

### refunds
`payment_id`, `amount_paise` (always the full payment in MVP), `reason`, `gateway_refund_id`, `status` (`pending | processed | failed`).

### payouts
One per completed paid event: `entries_count`, `gross_paise`, `commission_paise`, `net_paise`, `status` (`scheduled | on_hold | processing | paid | failed`), `scheduled_for`, `gateway_transfer_id`, `hold_reason`, `paid_at`.

### announcements, fixtures
Host posts to registrants; fixtures/results as uploaded files (`kind = fixtures | results`, optional `category_id`).

### reports
User reports about an event: `reason`, `details`, `status` (`open | resolved | dismissed`), `admin_note`.

### device_tokens, notifications
Expo push tokens per device; in-app notification inbox.

### app_settings
Key/value configuration (commission rate, minimum, launch offer, payout delay, hold times). Defaults in `BUSINESS_RULES.md` §1.

## 3. Access rules (RLS summary)

| Table | Public | Signed-in user | Host | Admin |
| --- | --- | --- | --- | --- |
| profiles | – | Own row | – | All |
| players | – | Own saved players | Via `host_event_entries()` only | Read |
| hosts | Read | Create own, update non-KYC fields | – | All |
| venues | Read | Create | – | – |
| events, categories | Read when `published/postponed/cancelled/completed` | – | Full access to own | All |
| registrations | – | Read own (as registrant) | Read entries of own events | All |
| payments, refunds | – | Read own | – | All |
| payouts | – | – | Read own | All |
| announcements, fixtures | Read for visible events | – | Write own events | – |
| reports | – | Create, read own | – | All |
| device_tokens, notifications | – | Own | – | – |

**Writes to registrations, payments, refunds, payouts and host KYC fields happen only in Edge Functions** using the service role, after validating with `packages/shared` rules.

## 4. Functions and triggers

| Name | Purpose |
| --- | --- |
| `is_admin()` | True if the current user is an admin |
| `events_denormalise()` | Copies venue city/state/location onto the event and builds the search vector |
| `hosts_protect_kyc()` | Blocks hosts from editing their own KYC fields |
| `host_event_entries(event_id)` | Returns the entries list (player names, gender, DOB, partner, registrant phone) for the event's host or an admin |

To add in later milestones (new migrations):
- Trigger blocking hosts from changing `events.status` / lifecycle timestamps directly (M2); status changes only via Edge Functions or admins
- `register_entry(...)` – atomic slot check + insert (M4)
- `search_events(lat, lng, radius_km, city, state, filters…)` – discovery query with distance (M3)
- Cron jobs: `expire-holds` (every minute), `complete-events` and `schedule-payouts` (hourly) (M4/M5)

## 5. Storage buckets

| Bucket | Contents | Access |
| --- | --- | --- |
| `banners` | Event banner images (max 2 MB, JPG/PNG/WebP) | Public read; host write to own event folder |
| `rules` | Rules PDFs (max 5 MB) | Public read; host write |
| `fixtures` | Fixture/result images or PDFs (max 10 MB) | Public read; host write |
| `avatars` | Profile photos | Public read; owner write |

Folder convention: `<bucket>/<event_id>/<file>` or `avatars/<profile_id>/<file>`.

## 6. Seed data (`supabase/seed.sql`, added in M0)

Pune demo data for development: 1 admin, 3 hosts (one KYC-verified), 6 venues across Pune (e.g. Kothrud, Baner, Viman Nagar, Hadapsar, Wakad, Aundh), 8 events in mixed states (draft, published free, published paid, full with waitlist, postponed, cancelled, completed), 2–4 categories each, and sample registrations. Never seed real personal data.
