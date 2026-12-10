# Instructions for AI coding agents

These rules apply to every task in this repository. Read this file fully before starting any work.

## 1. Read before you build

Before writing code for any task, read:

1. `docs/PRD.md` (what the product is)
2. `docs/ARCHITECTURE.md` (stack and repo layout)
3. `docs/BUSINESS_RULES.md` (money, refunds, slots, doubles)
4. `docs/DATA_MODEL.md` (database)
5. The section of `docs/MILESTONES.md` and `docs/SCREENS.md` that the task covers

If the task conflicts with these docs, **stop and ask**. Do not guess.

## 2. Scope discipline

- Build only what the current milestone asks for. Anything listed as "Out of scope" stays out.
- Do not add libraries, services or screens not named in the docs without asking first.
- Do not change business rules (commission, refunds, payouts, slot holds, waitlist, statuses). These live in `packages/shared/src/rules/` and in `app_settings`. If a rule seems wrong, ask.
- Do not remove or rename database columns, statuses or enums defined in `docs/DATA_MODEL.md` without asking.

## 3. Product rules that are easy to get wrong

- Players pay **exactly** the entry fee the host sets. Never add a convenience fee or any charge on top.
- Commission is deducted from the **host's payout**, never charged to the player.
- There is **no host approval step**. Entries are confirmed on payment (or immediately if free), first come, first served.
- There is **no automatic eligibility check** (age, gender, skill). Category rules are displayed; the player decides. Hosts can remove an entry that breaks rules, with a full refund.
- Search and browsing always show **all** tournaments. Never hide results based on the user's own profile.
- Users can register **someone else** (a child, friend or partner) as the player.
- In doubles, **one person registers the pair and pays one fee per pair**.
- Anyone can host. Hosts book venues themselves outside the app. There is no venue booking in the MVP.
- Money is stored as **integer paise** (`450` rupees = `45000`). Never use floats for money.
- Payments use the gateway's **test mode** only until launch.

## 4. Code standards

- TypeScript everywhere, `strict: true`. No `any` unless commented with a reason.
- Shared types, Zod schemas and business-rule functions live in `packages/shared`. Apps import from there; never duplicate rule logic in UI code.
- Every function in `packages/shared/src/rules/` has unit tests covering normal and edge cases.
- Database changes go through new SQL files in `supabase/migrations/` (never edit an applied migration).
- Every table has Row Level Security enabled with policies matching `docs/DATA_MODEL.md`.
- Secrets only in environment variables. Never commit keys. Update `.env.example` when adding a variable.
- Use Indian formats: `₹` with Indian digit grouping (`₹14,400`), dates as `12 Jan 2027`, times in IST.
- Every screen handles loading, empty and error states as described in `docs/SCREENS.md`.
- Keep components small; screens under `apps/mobile/app/`, reusable UI under `apps/mobile/src/components/`.

## 5. Definition of done (every task)

A task is done only when all of these are true:

- [ ] All acceptance criteria for the milestone are met and ticked in the PR description
- [ ] Lint, type-check and tests pass (`pnpm lint`, `pnpm typecheck`, `pnpm test`)
- [ ] New business logic has unit tests
- [ ] Migrations run cleanly on a fresh database (`supabase db reset`)
- [ ] Screens tested on an Android emulator or device; screenshots attached to the PR
- [ ] Docs updated if behaviour, schema or setup changed, and a line added to `docs/DECISIONS.md` for any decision made
- [ ] No out-of-scope work included

## 6. Pull requests

- One milestone (or one clearly named part of it) per PR. Branch name: `m<number>-<short-name>`, e.g. `m3-discovery`.
- PR title: `M3: Discovery – nearby list, filters, tournament page`.
- PR description must include:
  1. What was built (short list)
  2. The milestone's acceptance checklist, each item ticked or explained
  3. Screenshots or a short screen recording
  4. Anything not done, and why
  5. Any assumption made or question for the product owner
- Do not merge your own PR. The product owner merges after review.
