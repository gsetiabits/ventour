# Review process

Every milestone PR is reviewed against the docs before merge. Devin builds; the product owner merges.

## Loop

1. Devin finishes a milestone and opens a PR with the acceptance checklist ticked.
2. The product owner shares the PR link with the reviewer (Claude), with the GitHub repo connected so the code can be read directly.
3. The reviewer checks the PR against this list and returns notes in three groups: **Must fix**, **Should fix**, **Looks good**.
4. Paste the notes into Devin using the fix-up prompt in `PROMPTS.md`.
5. Re-review the fixes; merge when there are no Must-fix items.

## What every review checks

### Scope
- [ ] Only the milestone's scope; nothing from "Out of scope"
- [ ] Every acceptance criterion is ticked and actually true in the code (not just ticked)

### Product rules (`AGENTS.md` §3, `BUSINESS_RULES.md`)
- [ ] Player is charged exactly `fee_paise`; no added fees anywhere in UI, orders or receipts
- [ ] Commission only from host payout; uses `calculateCommission` + `app_settings`, not hard-coded numbers
- [ ] No host approval step; no automatic eligibility enforcement; nothing hidden from search based on the viewer's profile
- [ ] Status changes go through `canTransition`; slot logic atomic; refunds match the preset table
- [ ] Money as integer paise end to end; ₹ formatting via `formatMoney`

### Data and security
- [ ] Schema changes are new migrations; no edits to applied migrations
- [ ] RLS enabled and correct for new tables; no service-role key in the app
- [ ] Money/KYC/registration writes only in Edge Functions; webhooks verify signatures and are idempotent
- [ ] No full PAN or bank numbers stored; no secrets committed

### Quality
- [ ] Lint, typecheck, tests pass in CI; new rules have tests including edge cases
- [ ] Loading, empty and error states exist for every new screen (`SCREENS.md`)
- [ ] Screenshots attached and match the screen spec
- [ ] Docs and `DECISIONS.md` updated where behaviour or setup changed

## Severity guide

| Level | Examples |
| --- | --- |
| Must fix | Wrong money amount, rule broken, security/RLS gap, failing tests, missing acceptance criterion, out-of-scope work that adds risk |
| Should fix | Missing empty/error state, unclear copy, small UX deviations from `SCREENS.md`, missing test for an edge case |
| Nice to have | Refactors, naming, minor styling |
