# Architecture

## 1. Principles

- **Lean for a solo builder.** Use managed services (Supabase, Vercel, Expo EAS) instead of running servers.
- **One source of truth for rules.** Money, refund, slot and status logic lives in `packages/shared` as pure, tested functions, and is enforced again in the database / Edge Functions for anything involving money.
- **Database security first.** Row Level Security (RLS) on every table; the mobile app talks to Supabase directly with the user's session; privileged actions (payments, refunds, payouts, KYC) only run in Edge Functions with the service role.

## 2. Stack

| Layer | Choice | Notes |
| --- | --- | --- |
| Mobile app | React Native + **Expo** (SDK latest stable), **Expo Router**, TypeScript | Android + iOS from one codebase; EAS Build for binaries |
| UI | React Native Paper or Tamagui (pick one in M0 and record in `DECISIONS.md`) | Light theme first; support dark later |
| Data fetching | **TanStack Query** + `@supabase/supabase-js` | Cache, retries, optimistic updates |
| Forms / validation | React Hook Form + **Zod** (schemas from `packages/shared`) | Same schemas on client and Edge Functions |
| Backend | **Supabase**: Postgres + **PostGIS**, Auth (phone OTP), Storage, Edge Functions (Deno), Cron (`pg_cron`) | No custom server in MVP |
| Website + admin | **Next.js** (App Router) on **Vercel** | Public SSR tournament pages; `/admin` protected by admin role |
| Payments | **Razorpay** (test mode) – Orders, Checkout, Webhooks, Refunds; Route (linked accounts) for host payouts | Live keys only at launch |
| Push | Expo Notifications (FCM / APNs under the hood) | Store Expo push tokens per device |
| SMS | Provider via a thin adapter (e.g. MSG91 or Twilio); Supabase Auth SMS hook for OTP | India requires DLT registration for production SMS; use Supabase test OTP numbers in development |
| Maps | Google Maps SDK + Places Autocomplete | Venue picker, "near me" |
| Analytics | Firebase Analytics or PostHog (pick in M0) | Track funnel events listed in §7 |
| Errors | Sentry (mobile + web + Edge Functions) | |
| Monorepo | **pnpm** workspaces + **Turborepo** | |
| CI | GitHub Actions: lint, typecheck, test on every PR | |

## 3. Repository layout

```
ventour/
├── AGENTS.md
├── README.md
├── docs/
├── apps/
│   ├── mobile/            # Expo app (players + hosts)
│   │   ├── app/           # Expo Router screens
│   │   │   ├── (auth)/    # login, otp, profile-setup
│   │   │   ├── (tabs)/    # home, search, my-tournaments, account
│   │   │   ├── tournament/[id].tsx
│   │   │   ├── register/  # registration flow
│   │   │   └── host/      # host dashboard, create wizard, manage
│   │   └── src/
│   │       ├── components/
│   │       ├── hooks/
│   │       ├── lib/       # supabase client, query client, formatting
│   │       └── theme/
│   └── web/               # Next.js website + /admin
├── packages/
│   └── shared/
│       └── src/
│           ├── types/     # generated DB types + domain types
│           ├── schemas/   # Zod schemas
│           ├── rules/     # commission, refunds, payouts, slots, status transitions
│           └── format/    # money (paise→₹), dates (IST)
├── supabase/
│   ├── migrations/
│   ├── functions/         # Edge Functions
│   ├── seed.sql           # Pune demo data
│   └── config.toml
├── .github/workflows/ci.yml
├── .env.example
├── package.json
├── pnpm-workspace.yaml
└── turbo.json
```

## 4. Edge Functions (privileged server logic)

| Function | Trigger | Does |
| --- | --- | --- |
| `publish-event` | App call (host) | Checks publishing rules (`BUSINESS_RULES.md` §8, incl. KYC for paid), sets `published`, `published_at`, `slug` |
| `create-registration` | App call | Validates input, checks slots atomically, creates registration (`confirmed` if free, `payment_pending` with hold if paid, `waitlisted` if full) |
| `create-payment-order` | App call | Creates Razorpay order for a `payment_pending` registration; amount = category fee |
| `razorpay-webhook` | Razorpay | Verifies signature; on `payment.captured` confirms registration and records commission; on failure/expiry releases slot; on refund events updates refund status |
| `withdraw-registration` | App call | Applies refund preset (`rules/refunds.ts`), starts refund if eligible |
| `host-remove-entry` | App call (host) | Full refund, status `removed_by_host`, notifies registrant |
| `host-cancel-event` | App call (host) | Cancels event, refunds all paid entries, notifies everyone |
| `host-postpone-event` | App call (host) | New dates, opens 48 h refund window, notifies everyone |
| `host-kyc-submit` | App call (host) | Creates Razorpay linked account + validates bank account (test mode); stores only references and PAN last 4 |
| `expire-holds` | Cron, every minute | Expires `payment_pending` past `hold_expires_at`, promotes waitlist |
| `schedule-payouts` | Cron, hourly | Creates payout rows for completed events; releases due payouts unless on hold |
| `send-notification` | Internal | Push + SMS fan-out with templates |

All money-changing logic must be **idempotent** (safe to run twice, e.g. duplicate webhooks).

## 5. Environments

| Env | Supabase | Razorpay | App |
| --- | --- | --- | --- |
| Local | `supabase start` (Docker) | Test keys | Expo Go / dev client |
| Staging | Supabase project `ventour-staging` | Test keys | EAS preview build (internal testers) |
| Production | Supabase project `ventour-prod` | Live keys (at launch only) | Store builds |

Region: Supabase and Vercel in or near **Mumbai (ap-south-1)**.

## 6. Environment variables (`.env.example`)

```
EXPO_PUBLIC_SUPABASE_URL=
EXPO_PUBLIC_SUPABASE_ANON_KEY=
EXPO_PUBLIC_GOOGLE_MAPS_API_KEY=
EXPO_PUBLIC_RAZORPAY_KEY_ID=
NEXT_PUBLIC_SUPABASE_URL=
NEXT_PUBLIC_SUPABASE_ANON_KEY=
SUPABASE_SERVICE_ROLE_KEY=        # Edge Functions / server only
RAZORPAY_KEY_ID=
RAZORPAY_KEY_SECRET=
RAZORPAY_WEBHOOK_SECRET=
SMS_PROVIDER_API_KEY=
SENTRY_DSN=
```

## 7. Analytics events (minimum)

`app_open`, `login_success`, `home_viewed`, `filter_applied`, `search_performed`, `tournament_viewed`, `register_started`, `player_selected`, `payment_started`, `payment_success`, `payment_failed`, `registration_confirmed`, `waitlist_joined`, `withdraw_requested`, `host_profile_created`, `tournament_draft_saved`, `tournament_published`, `share_clicked`.

## 8. Deep links

- Web: `https://ventour.<domain>/t/<slug>` (domain to be confirmed).
- App scheme: `ventour://t/<slug>`; universal/app links configured in M8.
