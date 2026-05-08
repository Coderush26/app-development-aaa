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
- **6-state status machine** enforced by **Cloud Functions** (server-side; clients cannot skip steps).
- **Live courier on map** — server tick @ 1 Hz authoritative; client interpolates between snapshots @ 100 ms for smooth motion. Tap marker → name + vehicle + ETA.
- **Owner kitchen flow** — incoming list (real-time), Advance / Cancel buttons, menu CRUD with new dishes appearing in customer feed within ~1 s.
- **Real-time multi-device sync** via Firestore listeners.
- **AI/NLP search** powered by Gemini (`gemini-1.5-flash`) — query parsed server-side into a structured filter (cuisine, dietary, price, popularity, spicy) and applied to the menu. Key kept on the server.
- **Kill-restore** — every active order's state restores from Firestore on relaunch.

## Architecture

```
┌──────────────┐                                 ┌──────────────┐
│ Customer App │──┐                          ┌──→│ Owner App    │
│  (Flutter)   │  │                          │   │ (same APK)   │
└──────────────┘  ▼                          ▼   └──────────────┘
                ┌────────────────────────────┐
                │ Firestore (asia-south1)    │  ← real-time listeners
                │  • users / restaurants     │
                │  • orders / dishes         │
                └────────────────────────────┘
                       ▲          ▲          ▲
                       │          │          │
                ┌──────────────┐ ┌──────────────┐ ┌──────────────┐
                │ Storage      │ │ Cloud Funcs   │ │ Cloud        │
                │ (videos)     │ │ (state mch +  │ │ Scheduler    │
                │              │ │  NLP proxy)   │ │ (1Hz tick)   │
                └──────────────┘ └──────────────┘ └──────────────┘
                                       │
                                       ▼
                                ┌──────────────┐
                                │ Gemini API   │
                                └──────────────┘
```

**Why Cloud Functions:**
- Every order mutation (`placeOrder`, `advanceOrder`, `cancelOrder`) goes through a callable so the state-machine + fee math + courier dispatch are server-side. Clients cannot write directly to `orders/` (Firestore rules deny it).
- `courierTick` is a scheduled function that runs every 1 minute and ticks each active order at 1 Hz internally for 60 s, advancing position by `speed × dtSec` and flipping `delivered` on arrival. Cancellation race is handled by re-reading status inside a transaction.
- `nlpSearch` proxies the Gemini API so the key never enters the APK; same function applies the parsed filter to the dish catalog.

**Tech stack:**
- Flutter 3.38 / Dart 3.10
- Firebase (Blaze): Auth (email/password), Firestore, Storage, Cloud Functions, FCM
- Cloud Functions in TypeScript, region `asia-south1`
- Riverpod for state; go_router for navigation
- google_maps_flutter for the live courier map
- video_player + visibility_detector for the discovery feed
- Gemini (`gemini-1.5-flash`) via `@google/generative-ai` server-side

## Documented Assumptions

Per spec: *"Documented assumptions will be honored."*

1. **Courier speed cap:** `simSpeedMps = 50` m/s so a 5 km demo trip completes in ~100 s.
2. **Currency:** PKR; whole units. (`Rs 850`, etc.)
3. **Fees:** flat **delivery fee 50**, **service fee 5 %** of subtotal. Single source of truth in `app/lib/core/pricing.dart`, mirrored in `placeOrder` Cloud Function.
4. **Two seed accounts** in Demo Credentials. Role is implicit by the user's `users/{uid}` doc — there is no role selector.
5. **Map basemap:** Google Maps default tiles. Route between pickup and dropoff is rendered as a straight polyline (no third-party routing API).
6. **AI key:** Gemini key stored as a Cloud Functions secret (`GEMINI_KEY`); never enters the APK.
7. **No real fleet:** the courier "fleet" is 5 seeded names; one is picked at random when an order goes out for delivery.
8. **Min platform:** Android SDK 24 (Android 7.0+). iOS not built for this submission.

## State Machine

```
pending ──▶ confirmed ──▶ preparing ──▶ ready ──▶ out_for_delivery ──▶ delivered
   │            │             │          │
   │            │             │          │
   └────────────┴─────────────┴──────────┴───▶ cancelled
```

- **Customer** can cancel **only while `pending`**.
- **Owner** can cancel any state up to `ready`.
- The OFD → delivered transition is server-driven (`courierTick`), based on the deterministic distance / speed math.
- All transitions enforced by `advanceOrder` / `cancelOrder` Cloud Functions; Firestore rules block direct writes.

## Repo Layout

```
.
├── app/                       # Flutter project
│   ├── lib/
│   │   ├── core/              # theme, constants, pricing, geo, format
│   │   ├── models/            # AppUser, Dish, Order, Restaurant, ...
│   │   ├── services/          # AuthService, OrderService, NlpService
│   │   ├── providers/         # Riverpod providers
│   │   ├── widgets/           # shared async-state widgets
│   │   ├── features/          # auth, feed, dish, cart, order, owner, search
│   │   ├── app.dart           # MaterialApp + AuthGate
│   │   └── main.dart
│   ├── android/  ios/
│   └── pubspec.yaml
├── functions/                 # TypeScript Cloud Functions
│   ├── src/
│   │   ├── index.ts           # entrypoint, exports + region
│   │   ├── placeOrder.ts      # customer creates pending order
│   │   ├── advanceOrder.ts    # owner advances state machine
│   │   ├── cancelOrder.ts     # customer/owner cancellation
│   │   ├── courierTick.ts     # scheduled 1Hz tick + delivered flip
│   │   ├── nlpSearch.ts       # Gemini proxy + filter applier
│   │   ├── seed.ts            # one-off local seed (admin SDK)
│   │   └── utils/{auth,geo}.ts
│   ├── package.json
│   └── tsconfig.json
├── firestore.rules
├── firestore.indexes.json
├── storage.rules
├── firebase.json
└── README.md
```

## Local Development

```bash
# 1. Set up Firebase
firebase login
firebase use --add        # alias "default" → your Blaze project
cd app
dart pub global activate flutterfire_cli
flutterfire configure     # writes lib/firebase_options.dart + google-services.json

# 2. Paste your Google Maps API key into:
# app/android/app/src/main/AndroidManifest.xml (REPLACE_WITH_YOUR_GOOGLE_MAPS_API_KEY)

# 3. Set the Gemini key as a Functions secret
firebase functions:secrets:set GEMINI_KEY    # paste your key when prompted

# 4. Get a Firebase service-account JSON (Project Settings → Service accounts)
#    save as functions/service-account.json (gitignored)

# 5. Install function deps + seed the database
cd functions && npm install && npm run build
node lib/seed.js          # creates Auth users + Firestore docs

# 6. Deploy rules + functions
cd .. && firebase deploy --only firestore:rules,storage,functions

# 7. Run the app
cd app && flutter run
```

## Limitations

- Cloud Function cold start can introduce a ~1-2 s spinner on the first call after a quiet period. Pre-warm by hitting each callable once before judging starts.
- Two-device demo expects both clients to have decent network; sync latency on flaky Wi-Fi can momentarily exceed 1 s.

## License & Credits

- Code by Code Rush team (see commits).
- Built for Code Rush 2026 hackathon.
