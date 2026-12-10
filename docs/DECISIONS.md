# Decisions log

Add a line for every product or technical decision. Newest first.

| Date | Decision | Why |
| --- | --- | --- |
| 2026-12-10 | Name: **Ventour** (event + tour) | Sport-neutral; fits events later |
| 2026-12-10 | Launch in **Pune**, **badminton** only | Focus on one city and sport to solve cold start |
| 2026-12-10 | Players pay exactly the host's entry fee; no convenience fee | Simple, trusted pricing |
| 2026-12-10 | Commission **5% of entry fee, min ₹15**, deducted from host payout; gateway charges paid from it; none on free entries; optional zero-commission launch offer | Covers gateway costs, scales with fee |
| 2026-12-10 | **No host approval**; entries confirmed on payment, first come first served | Fewer steps for hosts and players |
| 2026-12-10 | **No automatic eligibility check** in MVP; category rules displayed only | Users register children/friends; keep it simple |
| 2026-12-10 | Search shows **all** tournaments regardless of viewer profile | People search on behalf of others |
| 2026-12-10 | Users can register themselves, saved players or new players | Parents register children; partners |
| 2026-12-10 | Doubles: one registrant, one fee per pair | Easiest to implement and understand |
| 2026-12-10 | Anyone can host; venues booked outside the app | Venue booking is a future feature |
| 2026-12-10 | Refund presets Flexible / Standard (default) / Strict; refunds 100% or 0% | Market-standard, simple |
| 2026-12-10 | Payout 3 working days after event end; KYC before paid publish | Protects players; standard marketplace practice |
| 2026-12-10 | Android + iOS together with React Native (Expo); Supabase backend; Next.js web | Solo-builder friendly, one codebase |
| 2026-12-10 | Payments in Razorpay **test mode** until launch | No live money before business setup |
| 2026-12-10 | Parental consent flow deferred | To revisit before launch |

## Decided at launch (not before)

- Business registration, GST, bank account
- Live payment gateway account and keys
- Final refund, cancellation and payout terms (defaults above are built and configurable)
- Legal review of Terms, Privacy, Host Terms, Refund Policy
- SMS DLT registration
- Domain, logo, colours and brand style
- Parental consent for under-18 players
