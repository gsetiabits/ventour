# Business Rules

These rules are the contract for money, entries and statuses. Implement them as pure functions in `packages/shared/src/rules/` with unit tests, and enforce money-related rules again in Edge Functions. Configurable values live in the `app_settings` table (defaults below), not hard-coded.

All money is **integer paise**. ₹1 = 100 paise.

## 1. Configurable settings (`app_settings`)

| Key | Default | Meaning |
| --- | --- | --- |
| `commission_rate_bps` | `500` | 5.00% (basis points) |
| `commission_min_paise` | `1500` | ₹15 minimum per paid entry |
| `launch_offer_until` | `null` | If set and the event's `published_at` is on/before this date, commission = 0 |
| `payout_delay_working_days` | `3` | Payout released N working days after the event ends |
| `complaint_window_hours` | `48` | Open reports in this window put the payout on hold |
| `slot_hold_minutes` | `10` | How long a `payment_pending` entry holds a slot |
| `waitlist_offer_hours` | `12` | How long a promoted waitlisted (paid) entry has to pay |
| `postpone_refund_window_hours` | `48` | After a postponement, players can request a full refund in this window |

## 2. What the player pays

- The player pays **exactly** `category.fee_paise`. No convenience fee, no tax line, nothing added.
- `fee_paise = 0` means free: no payment step, entry is confirmed immediately.
- In doubles the fee is **per pair**; one payment covers both players.

## 3. Commission

```
commission(fee) =
  0                                   if fee == 0
  0                                   if launch offer applies (see §1)
  min(fee, max(round(fee * rate_bps / 10000), min_paise))   otherwise
```

- Rounded to the nearest paisa (half up).
- Never more than the fee itself (protects very cheap entries).
- Charged **once per paid confirmed entry** (once per pair in doubles).
- Deducted from the host's payout. Never shown to or charged to the player.
- Gateway charges are paid by Ventour out of the commission. They are recorded (`payments.gateway_fee_paise`) for reporting but **do not** change the host's payout.
- **No commission is kept on refunded entries.**

Examples (rate 5%, min ₹15):

| Fee | Commission | Host gets per entry |
| --- | --- | --- |
| ₹0 | ₹0 | ₹0 |
| ₹10 | ₹10 (capped at fee) | ₹0 |
| ₹200 | ₹15 (minimum) | ₹185 |
| ₹450 | ₹22.50 | ₹427.50 |
| ₹1,000 | ₹50 | ₹950 |

## 4. Registration statuses

| Status | Meaning | Counts against slots? |
| --- | --- | --- |
| `payment_pending` | Checkout started, not paid yet; holds a slot until `hold_expires_at` | Yes |
| `confirmed` | Paid (or free) and in | Yes |
| `waitlisted` | Category was full; waiting for a slot | No |
| `expired` | Hold ran out without payment | No |
| `withdrawn` | Player withdrew (refund per preset) | No |
| `removed_by_host` | Host removed the entry (always full refund) | No |
| `cancelled` | Event was cancelled (always full refund) | No |

Allowed transitions (anything else is rejected):

```
(new) ─► payment_pending ─► confirmed
(new) ─► confirmed                       (free)
(new) ─► waitlisted ─► payment_pending   (promoted, paid)
              └──────► confirmed         (promoted, free)
payment_pending ─► expired
waitlisted ─► withdrawn
confirmed ─► withdrawn | removed_by_host | cancelled
payment_pending | waitlisted ─► cancelled   (event cancelled)
```

## 5. Categories

A tournament has 1+ categories. A category = one **event type** + one **age group** + a **skill level**, with its own fee and slot limit.

| Field | Values |
| --- | --- |
| Event type | `mens_singles`, `womens_singles`, `mens_doubles`, `womens_doubles`, `mixed_doubles` |
| Age group | `u11`, `u13`, `u15`, `u17`, `u19`, `open`, `o35`, `o45`, `o55` |
| Skill level | `all`, `beginner`, `intermediate`, `advanced` |
| Format | `knockout` (default), `league` |
| Scoring note | Optional text, e.g. "21 points, best of 3" |
| Fee | Paise, 0 = free |
| Max entries | Integer ≥ 2 (entries = players for singles, pairs for doubles) |
| Waitlist | On (default) / off |

Display labels: "Men's Singles · Open", "Mixed Doubles · 35+", "Girls' Singles · U-13" (use "Boys'/Girls'" for U-age groups, "Men's/Women's" otherwise).

Age-group meaning (shown as text, **not enforced**): U-13 = under 13 on the tournament start date; 35+ = 35 or older on the start date; Open = any age. Skill hints: Beginner = plays casually; Intermediate = plays regularly, knows rules and scoring; Advanced = plays competitively or in club matches.

**No automatic eligibility check in the MVP.** The rules are displayed; the registrant decides. Hosts can remove an entry that breaks the rules (full refund).

## 6. Slots, holds and waitlist

- `taken = count(confirmed) + count(payment_pending where hold_expires_at > now())`.
- Registration is open when the event is `published`, `now()` is between `registration_opens_at` and `registration_closes_at`, and the event is not cancelled.
- On register:
  - `taken < max_entries` → free: `confirmed`; paid: `payment_pending` with `hold_expires_at = now() + slot_hold_minutes`.
  - otherwise, waitlist on → `waitlisted` with the next `waitlist_position`; waitlist off → reject "Category full".
- The slot check and insert must be **atomic** (row lock on the category or a single SQL function) so two people cannot take the last slot.
- When a slot frees (expired, withdrawn, removed): promote the lowest `waitlist_position`:
  - free → `confirmed`;
  - paid → `payment_pending` with `hold_expires_at = now() + waitlist_offer_hours`, and notify ("A slot opened – pay by <time> to confirm").
- No promotions after `registration_closes_at`.
- The same player cannot hold two active entries (`payment_pending`, `confirmed`, `waitlisted`) in the same category. In doubles this applies to both players.

## 7. Refund presets (chosen by the host per tournament, default Standard)

| Situation | Flexible | Standard | Strict |
| --- | --- | --- | --- |
| Player withdraws before `registration_closes_at` | Full refund | Full refund | No refund |
| Player withdraws after registration closes, ≥ 24 h before `starts_at` | Full refund | No refund | No refund |
| Player withdraws < 24 h before `starts_at` | No refund | No refund | No refund |
| Host cancels the event | Full refund | Full refund | Full refund |
| Host removes the entry | Full refund | Full refund | Full refund |
| Event postponed, player opts out within window | Full refund | Full refund | Full refund |
| Host fails to run the event (admin decision) | Full refund | Full refund | Full refund |

- Refunds are always **100% or 0%** in the MVP (no partial refunds).
- Withdrawal is still allowed when no refund applies; the app must say clearly "No refund for this withdrawal" before confirming.
- Withdrawing from `waitlisted` or `payment_pending` never involves money.
- Refunds go to the original payment method via the gateway (typically 5–7 working days). Show this text to the user.
- Gateway charges on refunds are absorbed by Ventour.
- The refund policy text for the chosen preset is shown on the tournament page and the review screen before payment.

## 8. Event lifecycle

| Status | Meaning |
| --- | --- |
| `draft` | Host is editing; not visible to players |
| `published` | Visible; registration open/closed based on dates |
| `postponed` | New dates set; visible with a "Postponed" badge; reverts to `published` once the refund window ends |
| `cancelled` | All entries cancelled and refunded |
| `completed` | `ends_at` has passed (set automatically by cron) |
| `unpublished` | Removed by admin (moderation); not visible |

- Publishing requires: at least one category, venue, dates (`registration_closes_at` ≤ `starts_at` ≤ `ends_at`), and **host KYC verified if any category is paid**.
- Editing a published event notifies confirmed registrants when dates, venue, or category rules change. Fees and event type of a category with entries cannot be changed.
- A category with entries cannot be deleted; the host must cancel the event or remove entries first.

## 9. Postponement

- Host sets new dates; status `postponed`; `postponed_at = now()`.
- Confirmed players keep their entry and are notified with a "Request refund" action.
- Within `postpone_refund_window_hours` a player can opt out with a full refund regardless of preset.
- After the window, status returns to `published`.

## 10. Payouts to hosts

- KYC (PAN + bank account validated with a ₹1 test deposit through the gateway) is required before publishing any paid tournament. Store only gateway references, `pan_last4` and `bank_last4`.
- Funds stay with Ventour until the event ends.
- When an event becomes `completed`, create one payout row:
  - `gross = sum(fee of confirmed paid entries)`
  - `commission = sum(commission of those entries)`
  - `net = gross − commission`
  - (refunded entries are excluded from both gross and commission)
- `scheduled_for = ends_at date + payout_delay_working_days` working days (Mon–Fri, IST; public-holiday list optional).
- If any report on the event is `open` at release time, status = `on_hold` until an admin resolves it.
- Release via gateway transfer to the host's linked account (test mode until launch); status `paid` with `paid_at`.
- Host sees a statement: entries, gross, refunds (count), commission, net, status, date.
- Free tournaments create no payout.

## 11. Doubles

- One registrant registers the pair and pays one fee.
- Player 1 = chosen from "Myself / saved player / new player"; Player 2 = chosen the same way (past partners shown first).
- Partner needs: name, date of birth, gender, and phone (phone required for the partner so they get the SMS).
- On confirmation, the partner receives an SMS: tournament, category, date, venue, registered by whom.
- Partner can be changed by the registrant until `registration_closes_at` (no money change).
- Commission charged once per pair.

## 12. Host removing an entry

- Host picks a reason (`breaks_category_rules`, `duplicate`, `other` + note).
- Full refund for paid entries; status `removed_by_host`; registrant notified with the reason; waitlist promotion runs.

## 13. Reports

- Any logged-in user can report a published event (reason: fake, misleading, unsafe, other + details).
- Reports are visible only to admins. Open reports at payout time put the payout on hold.
