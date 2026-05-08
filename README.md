# Bites — Code Rush 2026 (App Development)

A single Flutter binary that holds two roles. Customers swipe a TikTok-style
vertical video feed of dishes, order in two taps, and watch a courier on a live
map until food arrives. Restaurant owners use the same app under a different
role to receive orders and walk them through a kitchen state machine. Search
is natural-language ("spicy vegetarian under 500" → structured filters).

## Demo Credentials

| Role | Email | Password |
|---|---|---|
| Customer | `customer@demo.com` | `Demo!2026` |
| Owner | `owner@demo.com` | `Demo!2026` |

The seed script creates both accounts; the app routes by `users/{uid}.role`.

## Install

1. Download the latest APK from the GitHub Releases page (link added before submission).
2. On Android, allow install from unknown sources, install, open.
3. Sign in with one of the credentials above. Min SDK 24.

## What Works

- **Vertical video discovery feed** — auto-play on visible page, single audio track at a time, tap dish info for full detail screen.
- **Cart + checkout** — single-restaurant rule (confirm dialog before swap), quantity controls, consistent fee math across every screen, mock payment.
- **6-state status machine** enforced by Firestore Security Rules (server-side; clients cannot skip steps).
- **Live courier on map** — deterministic time-based interpolation @ 100 ms client tick, smooth motion, ETA + courier name + vehicle on tap.
- **Owner kitchen flow** — incoming list (real-time), Advance / Cancel buttons, menu CRUD with new dishes appearing in customer feed within ~1 s.
- **Real-time multi-device sync** via Firestore listeners.
- **AI/NLP search** powered by Gemini (`gemini-1.5-flash`) — query parsed into a structured filter (cuisine, dietary, price, popularity, spicy) and applied to the menu.
- **Kill-restore** — every active order's state restores from Firestore on relaunch.

## Architecture

```
┌──────────────┐                         ┌──────────────┐
│ Customer App │──┐                  ┌──→│ Owner App    │
│  (Flutter)   │  │                  │   │ (same APK)   │
└──────────────┘  ▼                  ▼   └──────────────┘
                ┌────────────────────────┐
                │ Firestore (asia-south1) │  ← single shared state
                │  • users / restaurants  │     all transitions guarded
                │  • orders / dishes      │     by firestore.rules
                └────────────────────────┘
                              ▲
                              │
                       ┌──────────────┐
                       │ Gemini API    │
                       │ (NLP search)  │
                       └──────────────┘
```

**Spark-plan choice (no Cloud Functions):**
- The state machine is enforced **entirely in Firestore Security Rules**. Every transition (`pending → confirmed → preparing → ready → out_for_delivery → delivered`, plus cancellation) is enumerated in `firestore.rules`. Clients write directly; rules reject any disallowed transition or actor. This is server-side enforcement — the rules run on Firebase's servers.
- The **courier "tick"** is deterministic. When status flips to `out_for_delivery` the order doc records `dispatchedAt`, `pickup`, `dropoff`, `simSpeedMps`. Both clients independently compute current position from elapsed wall-clock time. Result: zero jitter, no cold starts, identical position on every device. When position reaches dropoff, either client writes `status = delivered` (rules allow only this transition once OFD).
- **NLP search** calls Gemini directly from the client. The Gemini key is stored in `app/lib/core/secrets.dart` (gitignored) and restricted to the Android package SHA-1 in Google Cloud Console — leaking the APK does not yield a usable key.

**Tech stack:**
- Flutter 3.38 / Dart 3.10
- Firebase: Auth (email/password), Firestore — no Storage, no Cloud Functions (Spark plan)
- Riverpod for state; go_router for navigation
- google_maps_flutter for the live courier map
- video_player + visibility_detector for the discovery feed
- Dish videos bundled in `app/assets/videos/` (no Firebase Storage; the
  DishVideoTile auto-detects asset paths vs `https://...` URLs so a public CDN
  works too)
- google_generative_ai (Gemini) for NLP

## Documented Assumptions

Per spec: *"Documented assumptions will be honored."*

1. **Courier speed cap:** `simSpeedMps = 50` m/s so a 5 km demo trip completes in ~100 s.
2. **Currency:** PKR; whole units. (`Rs 850`, etc.)
3. **Fees:** flat **delivery fee 50**, **service fee 5 %** of subtotal. Single source of truth in `app/lib/core/pricing.dart`, mirrored in `firestore.rules`.
4. **Two seed accounts** in Demo Credentials. Role is implicit by the user's `users/{uid}` doc — there is no role selector.
5. **Map basemap:** Google Maps default tiles. Route between pickup and dropoff is rendered as a straight polyline (no third-party routing API).
6. **AI key:** Gemini key is bundled in the APK but **API-restricted to the app's package SHA-1** in Google Cloud. Documented trade-off vs running a server proxy.
7. **No fleet:** the courier "fleet" is 5 seeded names; one is picked at random when an order goes out for delivery. The same fake courier may appear in two simultaneous demo orders.
8. **Push notifications, Stripe:** not implemented (would require a server / Blaze plan).
9. **Dish media:** videos are **bundled in the APK** under `app/assets/videos/d1..d6.mp4`. Owner's "Add Dish" form takes a URL string (paste a public link) — no in-app upload, since Firebase Storage requires Blaze. Documented Spark trade-off.
10. **Min platform:** Android SDK 24 (Android 7.0+). iOS not built for this submission.

## State Machine

```
pending ──▶ confirmed ──▶ preparing ──▶ ready ──▶ out_for_delivery ──▶ delivered
   │            │             │          │
   │            │             │          │
   └────────────┴─────────────┴──────────┴───▶ cancelled
```

- **Customer** can cancel **only while `pending`**.
- **Owner** can cancel any state up to `ready`.
- The OFD → delivered transition is **client-triggered** when the deterministic timer says the courier reached the dropoff, rules permit only this transition once OFD.
- All transitions enforced server-side by `firestore.rules`.

## Repo Layout

```
.
├── app/                       # Flutter project
│   ├── lib/
│   │   ├── core/              # theme, constants, pricing, geo, secrets
│   │   ├── models/            # AppUser, Dish, Order, Restaurant, ...
│   │   ├── services/          # AuthService, OrderService, NlpService
│   │   ├── providers/         # Riverpod providers
│   │   ├── widgets/           # shared async-state widgets
│   │   ├── features/          # auth, feed, dish, cart, order, owner, search
│   │   ├── app.dart           # MaterialApp + AuthGate
│   │   └── main.dart
│   ├── android/  ios/
│   └── pubspec.yaml
├── functions/                 # Local admin scripts (NOT Cloud Functions)
│   └── src/seed.ts            # one-off seed: users + dishes + couriers
├── firestore.rules            # state machine + auth + immutable role
├── firestore.indexes.json
├── storage.rules
├── firebase.json
└── README.md
```

> `functions/` exists only because `seed.ts` is run locally with `node` and the
> firebase-admin SDK. We deploy **no** Cloud Functions on the Spark plan.

## Local Development

```bash
# 1. Set up Firebase
firebase login
firebase use --add        # alias "default" → your Spark project
cd app
dart pub global activate flutterfire_cli
flutterfire configure     # writes lib/firebase_options.dart + google-services.json

# 2. Paste your Gemini key
cp lib/core/secrets.example.dart lib/core/secrets.dart
# edit lib/core/secrets.dart

# 3. Paste your Google Maps API key into:
# android/app/src/main/AndroidManifest.xml (REPLACE_WITH_YOUR_GOOGLE_MAPS_API_KEY)

# 4. Drop 6 short MP4s into app/assets/videos/d1..d6.mp4
#    (or replace videoUrl strings in functions/src/seed.ts with public URLs)

# 5. Get a Firebase service-account JSON (Project Settings → Service accounts)
# save as functions/service-account.json (gitignored)

# 6. Seed the database (creates Auth users + Firestore docs)
cd ../functions && npm install && npm run seed

# 7. Deploy rules (Spark plan — Firestore only, no Storage/Functions)
cd .. && firebase deploy --only firestore:rules

# 8. Run the app
cd app && flutter run
```

## Limitations

- Two-device demo expects both clients to have decent network. Sync latency on flaky Wi-Fi can momentarily exceed 1 s.
- Courier "tick" is computed only while at least one client viewing the order is in the foreground; if both clients are killed mid-trip, the order will still be at OFD when reopened, but the position is correct (derived from `dispatchedAt`). The status flips to `delivered` the next time any client opens the order after the trip duration has elapsed.
- Push notifications, real Stripe, multiple saved addresses, and reviews/ratings are bonus features and may or may not ship in the final build.

## License & Credits

- Code by Code Rush team (see commits).
- Built for Code Rush 2026 hackathon.
