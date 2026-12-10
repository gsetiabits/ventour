# Screens (MVP)

Every screen must handle **loading** (skeletons, not spinners on full screens), **empty** and **error** (message + retry) states. Keep taps to a minimum: the core player path is Home → Tournament → Category → Who's playing → Review → Pay.

Navigation: bottom tabs **Home · Search · My Tournaments · Account**. Host features live under Account → **Hosting** (or a "Host" switch once the user has a host profile).

---

## A. Auth and onboarding

### A1. Welcome
Logo, one-line value ("Find and join badminton tournaments in Pune"), **Continue with phone**. Links to Terms and Privacy.

### A2. Phone number
+91 prefilled, 10-digit input, **Send OTP**. Error: invalid number, too many attempts.

### A3. OTP
6-digit input with auto-read on Android, resend timer (30 s), change number. Error: wrong/expired code.

### A4. Profile setup (first login only)
Full name, date of birth (date picker), gender (Male / Female / Other), city (default Pune) and state. **Save**. Creates `profiles` row and the `is_self` player.

### A5. Location permission
Explain why ("to show tournaments near you"). Allow → GPS; Not now → city picker (default Pune).

---

## B. Discovery

### B1. Home
- Top: location chip ("Near Kothrud · 10 km" / "Pune" / "Maharashtra") → opens location sheet (B3).
- Quick filter chips: **This weekend**, **Free**, **Singles**, **Doubles**, **Open for registration**.
- List of tournament cards sorted by nearest upcoming. Card: banner, title, date(s), venue + distance, fee range ("Free" / "₹300–₹600"), categories summary ("4 categories"), status badge (Open · Closing soon · Full · Postponed · Cancelled).
- Pull to refresh; infinite scroll.
- Empty: "No tournaments near you yet" + widen-radius button + "Host one" button.

### B2. Filters sheet
Date range, fee (Free / Paid / max fee slider), event type, age group, skill level, registration status, sort (Nearest / Soonest / Newest). **Apply** and **Reset**. Never filters by the viewer's own profile.

### B3. Location sheet
Use my location + radius (5 / 10 / 25 / 50 km) · pick city · pick state · All India.

### B4. Search
Search box (tournament, host, venue), recent searches, results list using the same card.

### B5. Tournament detail
- Banner, title, host name (+ verified badge), share button, report (overflow menu).
- Dates, reporting time, venue name + address + mini map + **Directions**.
- Registration window and status.
- **Categories list**: label ("Mixed Doubles · 35+"), skill level, format, fee ("₹600 per pair" / "Free"), slots ("12 of 32 left" / "Full – join waitlist"), scoring note. Tap → registration (C1).
- Description, rules (text + PDF link), prizes.
- **Refund policy** for the chosen preset, in plain words.
- Contact host (call / WhatsApp link).
- Announcements and fixtures/results (when posted).
- States: postponed banner with new dates; cancelled banner (no registration); registration not open yet / closed.

---

## C. Registration

### C1. Who's playing?
- For singles: one player picker. For doubles: **Player 1** and **Player 2** pickers.
- Picker options: **Myself** (default for Player 1), saved players, past partners (doubles), **+ Add new player** (C2).
- Shows the category rules as text under the title ("Under 13 on 14 Feb 2027 · Girls' Singles"). No eligibility enforcement.
- **Continue**.

### C2. Add player (sheet)
Full name, date of birth, gender, phone (required if used as a doubles partner), relation (Child / Friend / Partner / Other), "Save for later" (on by default).

### C3. Review
Tournament, category, date, venue, player(s), fee (exact amount, no extras), refund policy summary, category rules reminder. Buttons: **Pay ₹450** (paid) or **Confirm entry** (free). If full: **Join waitlist** with explanation.
Shows a hold timer once a paid hold is created ("Slot held for 9:41").

### C4. Payment
Razorpay checkout. On success → C5. On failure/cancel → back to C3 with "Payment didn't go through" and **Try again** (while hold is valid). Hold expired → "Your slot was released" and re-check availability.

### C5. Confirmation
Success state, entry summary, **Add to calendar**, **Directions**, **Share**, **View my entries**. For doubles: "We've sent the details to <partner> by SMS."

---

## D. My Tournaments

### D1. List
Tabs **Upcoming** / **Past**. Card: tournament, category, player name(s), date, status chip (Confirmed · Payment pending · Waitlisted #3 · Withdrawn · Removed · Cancelled · Refunded).

### D2. Entry detail
Status and timeline, player(s), venue + directions, receipt (amount, payment id, date), refund status if any, announcements, fixtures/results.
Actions: **Pay now** (payment pending / waitlist offer), **Change partner** (doubles, before close), **Withdraw** → confirmation sheet stating exactly whether a refund applies ("Full refund of ₹450 to your original payment method in 5–7 working days" or "No refund for this withdrawal under the host's Standard policy"). Postponed events: **Keep my entry** / **Request refund** (within window).

---

## E. Account

### E1. Account home
Profile card, **Saved players**, **Hosting** (create host profile or open host dashboard), **Notifications**, Help (contact email/WhatsApp), Legal pages, Log out, Delete account.

### E2. Edit profile
Same fields as A4. Changes sync to the `is_self` player.

### E3. Saved players
List, add, edit, delete (cannot delete a player with active entries).

### E4. Notifications inbox
List with read/unread; tap opens the related screen.

---

## F. Hosting

### F1. Become a host
Display name, short bio, contact phone. **Create host profile**.

### F2. Host dashboard
Tabs **Drafts / Live / Past**. Card: title, dates, entries filled ("46 / 64"), money collected (paid events), status. **+ Create tournament**. KYC banner if not verified ("Verify to publish paid tournaments").

### F3. Create tournament wizard (autosaves as draft)
1. **Basics** – title, banner upload, description, rules text / PDF.
2. **Venue & dates** – venue search (Google Places) or pick a past venue; start and end date-time; reporting time; registration opens/closes; open to (local / city / state / national).
3. **Categories** – add one or more: event type, age group, skill level, format, fee (₹, 0 = free; label "per pair" for doubles), max entries, waitlist on/off, scoring note. Duplicate a category for speed.
4. **Registration & refunds** – refund preset (Flexible / Standard / Strict) with plain-language explanation of each.
5. **Prizes & contact** – prize details, contact phone, WhatsApp link.
6. **Review & publish** – full preview as players will see it; **Publish** (blocked with reason if KYC needed or fields missing) or **Save draft**.

### F4. KYC
PAN, name as on PAN, bank account number, IFSC, account holder name → submit → status (Pending / Verified / Rejected + reason). Explain why ("so we can pay you after your tournament").

### F5. Manage tournament
- Header: status, dates, share link, **Edit**, overflow (**Close registration**, **Extend deadline**, **Postpone**, **Cancel tournament**).
- **Entries** tab: per-category list (player/pair names, gender, age, registrant phone, status, fee), search, status filter, **Remove entry** (reason required, confirms full refund), **Export CSV**.
- **Updates** tab: post an announcement (push + SMS), history.
- **Fixtures & results** tab: upload image/PDF per category, label as fixtures or results.
- **Money** tab (paid events): collected, refunds, commission, expected payout and date, payout status.

### F6. Postpone / Cancel sheets
Postpone: new dates + message; explains players get a 48-hour refund window. Cancel: reason; explains all paid entries are refunded in full. Both require typing the tournament name to confirm.

---

## G. Website (Next.js)

- **Home / Browse**: city and filter controls, tournament cards.
- **Tournament page** `/t/<slug>`: same content as B5, SEO meta and share preview image, **Open in app** / store badges; registration happens in the app for MVP.
- **Host page** `/h/<host-id>`: host name, badge, upcoming tournaments.
- **Legal**: `/terms`, `/privacy`, `/host-terms`, `/refunds`, `/guidelines`, `/grievance`.

## H. Admin panel (`/admin`, admins only)

- **Dashboard**: counts (live tournaments, registrations today, payouts due, open reports).
- **Hosts / KYC**: queue with approve / reject (reason).
- **Tournaments**: search, view, unpublish (reason), view entries.
- **Reports**: list, open → resolve / dismiss with note.
- **Registrations & payments**: search by phone, payment id or event; issue manual refund.
- **Payouts**: list by status; hold (reason) / release / mark paid.
- **Settings**: edit `app_settings` values with validation.
