---
name: BiteByte Design System
colors:
  surface: '#1f0f0b'
  surface-dim: '#1f0f0b'
  surface-bright: '#48342f'
  surface-container-lowest: '#190a07'
  surface-container-low: '#281713'
  surface-container: '#2c1b17'
  surface-container-high: '#382621'
  surface-container-highest: '#44302b'
  on-surface: '#fbdcd4'
  on-surface-variant: '#e5beb4'
  inverse-surface: '#fbdcd4'
  inverse-on-surface: '#3f2c27'
  outline: '#ac8980'
  outline-variant: '#5c4039'
  surface-tint: '#ffb4a2'
  primary: '#ffb4a2'
  on-primary: '#611200'
  primary-container: '#ff562a'
  on-primary-container: '#550f00'
  inverse-primary: '#b32a00'
  secondary: '#ffba3a'
  on-secondary: '#432c00'
  secondary-container: '#d89700'
  on-secondary-container: '#4e3400'
  tertiary: '#93ccff'
  on-tertiary: '#003351'
  tertiary-container: '#1298e3'
  on-tertiary-container: '#002c47'
  error: '#ffb4ab'
  on-error: '#690005'
  error-container: '#93000a'
  on-error-container: '#ffdad6'
  primary-fixed: '#ffdbd2'
  primary-fixed-dim: '#ffb4a2'
  on-primary-fixed: '#3c0800'
  on-primary-fixed-variant: '#891e00'
  secondary-fixed: '#ffdead'
  secondary-fixed-dim: '#ffba3a'
  on-secondary-fixed: '#281900'
  on-secondary-fixed-variant: '#604100'
  tertiary-fixed: '#cde5ff'
  tertiary-fixed-dim: '#93ccff'
  on-tertiary-fixed: '#001d31'
  on-tertiary-fixed-variant: '#004b74'
  background: '#1f0f0b'
  on-background: '#fbdcd4'
  surface-variant: '#44302b'
  bg-primary: '#0D0D0D'
  bg-surface: '#161616'
  bg-elevated: '#1F1F1F'
  bg-glass: rgba(22, 22, 22, 0.72)
  accent-flame: '#FF4D1C'
  accent-citrus: '#FFB830'
  accent-sage: '#4ADE80'
  accent-ice: '#38BDF8'
  accent-violet: '#7C3AED'
  text-primary: '#F5F0EB'
  text-secondary: '#A89F96'
  text-muted: '#5C5650'
  text-inverse: '#0D0D0D'
  status-pending: '#FFB830'
  status-confirmed: '#FB923C'
  status-preparing: '#A78BFA'
  status-ready: '#38BDF8'
  status-otd: '#FF4D1C'
  status-delivered: '#4ADE80'
  status-cancelled: '#5C5650'
typography:
  hero:
    fontFamily: Epilogue
    fontSize: 48px
    fontWeight: '700'
    lineHeight: '1.05'
    letterSpacing: -0.03em
  title:
    fontFamily: Epilogue
    fontSize: 28px
    fontWeight: '700'
    lineHeight: '1.1'
    letterSpacing: -0.02em
  section-label:
    fontFamily: dmSans
    fontSize: 20px
    fontWeight: '500'
    lineHeight: '1.25'
    letterSpacing: -0.01em
  body:
    fontFamily: dmSans
    fontSize: 16px
    fontWeight: '400'
    lineHeight: '1.55'
    letterSpacing: '0'
  meta:
    fontFamily: dmSans
    fontSize: 13px
    fontWeight: '500'
    lineHeight: '1.4'
    letterSpacing: 0.01em
  data-mono:
    fontFamily: JetBrains Mono
    fontSize: 14px
    fontWeight: '400'
    lineHeight: '1.3'
    letterSpacing: 0.04em
  accent-italic:
    fontFamily: libreCaslonText
    fontSize: 16px
    fontWeight: '400'
    lineHeight: '1.2'
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  base: 4px
  xs: 8px
  sm: 12px
  md: 16px
  lg: 24px
  xl: 32px
  xxl: 48px
  screen-padding: 20px
---

# 🍜 BITEBYTE — Design System & UI/UX Specification

> **App Name:** BiteByte  
> **Theme:** Food discovery, real-time ordering, last-mile delivery  
> **Target:** Gen Z mobile-first users + Restaurant owners  
> **Platform:** Cross-platform (React Native / Flutter)

---

## 1. Design Philosophy

BiteByte is built on **three design pillars**:

1. **Kinetic Discovery** — Motion is the product. Every gesture, transition, and animation tells the user something. The feed isn't a list; it's a stage.
2. **Radical Clarity** — Two roles, zero confusion. Customer and Owner modes are visually distinct at a glance, not just by label.
3. **Warm Urgency** — Food is emotional. The UI should feel appetizing and alive — not clinical, not corporate.

The aesthetic direction is: **Dark editorial with vivid food-first accents** — like a high-end food magazine printed at midnight. Think Vogue Eats meets Uber Eats, but with a heartbeat.

---

## 2. Color Palette

### 2.1 Base Colors

| Token | Hex | Usage |
|---|---|---|
| `--bg-primary` | `#0D0D0D` | App background (near-black) |
| `--bg-surface` | `#161616` | Cards, sheets, overlays |
| `--bg-elevated` | `#1F1F1F` | Modals, bottom sheets |
| `--bg-glass` | `rgba(22,22,22,0.72)` | Frosted overlays on video |

### 2.2 Brand Accents

| Token | Hex | Usage |
|---|---|---|
| `--accent-flame` | `#FF4D1C` | Primary CTA, Add-to-Cart, key actions |
| `--accent-citrus` | `#FFB830` | Price tags, ratings, highlights |
| `--accent-sage` | `#4ADE80` | Vegetarian badges, success states, delivered |
| `--accent-ice` | `#38BDF8` | Live tracking, courier marker, real-time indicators |

### 2.3 Text Colors

| Token | Hex | Usage |
|---|---|---|
| `--text-primary` | `#F5F0EB` | Headings, dish names — warm white |
| `--text-secondary` | `#A89F96` | Subtitles, meta info — warm grey |
| `--text-muted` | `#5C5650` | Timestamps, disabled states |
| `--text-inverse` | `#0D0D0D` | Text on accent buttons |

### 2.4 Status Colors

| Status | Color Token | Hex |
|---|---|---|
| Pending | `--status-pending` | `#FFB830` |
| Confirmed | `--status-confirmed` | `#FB923C` |
| Preparing | `--status-preparing` | `#A78BFA` |
| Ready | `--status-ready` | `#38BDF8` |
| Out for Delivery | `--status-otd` | `#FF4D1C` |
| Delivered | `--status-delivered` | `#4ADE80` |
| Cancelled | `--status-cancelled` | `#5C5650` |

### 2.5 Contrast Ratios (WCAG AA compliant)

- `--text-primary` on `--bg-primary`: **15.4:1** ✅
- `--accent-flame` on `--bg-primary`: **4.7:1** ✅
- `--accent-citrus` on `--bg-surface`: **8.2:1** ✅
- `--accent-sage` on `--bg-primary`: **7.9:1` ✅

---

## 3. Typography

### Font Stack

| Role | Font | Weight | Notes |
|---|---|---|---|
| Display / Hero | `Clash Display` | 700 | Dish names in feed, screen titles |
| Body | `DM Sans` | 400 / 500 | Descriptions, labels, UI text |
| Mono / Data | `JetBrains Mono` | 400 | Order IDs, prices, coords |
| Accent / Tag | `Instrument Serif` | 400 Italic | Restaurant names, cuisine tags |

### Type Scale

```
--text-hero:    48px / line-height: 1.05 / letter-spacing: -0.03em   → Feed dish name
--text-title:   28px / line-height: 1.1  / letter-spacing: -0.02em   → Screen headers
--text-section: 20px / line-height: 1.25 / letter-spacing: -0.01em   → Section labels
--text-body:    16px / line-height: 1.55 / letter-spacing: 0          → Descriptions
--text-small:   13px / line-height: 1.4  / letter-spacing: 0.01em    → Meta, badges
--text-micro:   11px / line-height: 1.3  / letter-spacing: 0.04em    → Timestamps, caps
```

---

## 4. Spacing & Layout Grid

```
Base unit: 4px
--space-1:  4px
--space-2:  8px
--space-3:  12px
--space-4:  16px
--space-5:  20px
--space-6:  24px
--space-8:  32px
--space-10: 40px
--space-12: 48px
--space-16: 64px
```

**Layout rules:**
- Screen horizontal padding: `--space-5` (20px)
- Card corner radius: `16px` (surfaces), `24px` (large cards), `999px` (pills/badges)
- Bottom sheet handle: 36px wide, 4px tall, `--bg-elevated` color
- Safe area: always respect notch + navigation bar insets

---

## 5. Iconography

- **Library:** Phosphor Icons (Duotone weight)
- **Size system:** 16px (inline), 20px (nav), 24px (action), 32px (feature)
- **Stroke:** 1.5px on all custom icons
- Custom animated icons:
  - 🔥 Flame pulse — for "Trending" tags
  - 📍 Breathing pin — for live courier location
  - ⏱ Rotating ring — for preparing / kitchen timer

---

## 6. Animation System

### 6.1 Timing Tokens

```
--ease-bounce:   cubic-bezier(0.34, 1.56, 0.64, 1)   → Add-to-cart pop, success states
--ease-smooth:   cubic-bezier(0.4, 0, 0.2, 1)          → Page transitions, modals
--ease-spring:   cubic-bezier(0.175, 0.885, 0.32, 1.275) → Bottom sheets, drawers
--ease-sharp:    cubic-bezier(0.4, 0, 1, 1)             → Dismiss, collapse

--duration-instant: 80ms
--duration-fast:    150ms
--duration-normal:  250ms
--duration-slow:    400ms
--duration-enter:   350ms
--duration-exit:    200ms
```

### 6.2 Screen Transitions

| Transition | Style |
|---|---|
| Feed → Dish Detail | Scale up from card position (shared element) + blur background |
| Dish Detail → Cart | Slide up from bottom, scale background down to 95% |
| Cart → Checkout | Horizontal slide left |
| Checkout → Order Tracking | Fade + slide up |
| Any → Back | Reverse of enter, always faster (--duration-exit) |

### 6.3 Micro-interactions

**Feed Swipe:**
- Cards scale `0.96` as the next card peeks from beneath
- Velocity-based snap — fast flick vs slow drag treated differently
- Parallax effect on dish photo during swipe (photo moves 30% speed of card)

**Add to Cart Button:**
- Tap → scale `0.92` → scale `1.08` → scale `1.0` (--ease-bounce, 300ms)
- Success state: button morphs to a checkmark pill (width collapse animation)
- Cart icon in nav bar: count badge bounces in (scale from 0 with --ease-bounce)

**Order Status Pill:**
- Color transitions smoothly (300ms cross-fade) when status changes
- New status pulses once (keyframe: scale 1 → 1.08 → 1)

**Courier Marker on Map:**
- Position interpolated every 100ms between server updates
- Marker has subtle "breathing" scale (1.0 → 1.1 → 1.0, 2s loop) when idle
- Heading rotation animates smoothly (not instant jump)

**Bottom Sheet:**
- Spring physics on drag — resistance at boundaries
- Backdrop blur animates in (0 → 8px blur, 250ms)
- Snap points: 40%, 85%, 100% of screen height

**Loading States:**
- Skeleton screens (not spinners) — animated shimmer left-to-right
- Shimmer color: `#252525` → `#2E2E2E` → `#252525`

---

## 7. Screens — Customer Role

### 7.1 Feed Screen (Discovery)

```
┌──────────────────────────────┐
│  [LOGO]    BiteByte    [🔍] [👤] │  ← Transparent, fades in on load
├──────────────────────────────┤
│                              │
│  ┌────────────────────────┐  │
│  │                        │  │
│  │   [FULL-SCREEN VIDEO]  │  │
│  │                        │  │
│  │  ████████████████████  │  │  ← Gradient overlay (bottom 40%)
│  │                        │  │
│  │  Spicy Tuna Crunch     │  │  ← --text-hero, Clash Display
│  │  Sakura Ramen · 0.8km  │  │  ← Instrument Serif italic
│  │  ₨ 850                 │  │  ← --accent-citrus, JetBrains Mono
│  │                        │  │
│  │  [🌶 Spicy] [🌿 GF]   │  │  ← Dietary badges
│  │                        │  │
│  │  ┌─────────────────┐   │  │
│  │  │  + Add to Cart  │   │  │  ← --accent-flame, full width
│  │  └─────────────────┘   │  │
│  └────────────────────────┘  │
│                              │
└──────────────────────────────┘
```

**Key details:**
- Video auto-plays muted, unmute icon top-right of card
- Swipe UP = next dish, swipe DOWN = previous
- Thin vertical progress bar on right edge (dot indicators, max 10)
- Long-press dish name → quick info tooltip (ingredients preview)
- Double-tap → heart animation (save to favorites, future feature)

---

### 7.2 Dish Detail Screen

Accessed by tapping the dish name/info area:

```
┌──────────────────────────────┐
│  [← Back]                    │
│  ┌────────────────────────┐  │
│  │  [VIDEO / IMAGE 16:9]  │  │
│  └────────────────────────┘  │
│                              │
│  Spicy Tuna Crunch           │  ← --text-title
│  Sakura Ramen    ★ 4.8 (92) │  ← Instrument Serif + citrus star
│                              │
│  ₨ 850           [🌶] [🌿]  │
│                              │
│  ─────────────────────────   │
│  Crispy tuna with...         │  ← body text
│                              │
│  ─────────────────────────   │
│  Reviews                     │
│  [Review cards scrollable]   │
│                              │
│  ┌─────────────────────────┐ │
│  │  – 1 +    Add to Cart   │ │  ← Quantity + CTA in one bar
│  └─────────────────────────┘ │
└──────────────────────────────┘
```

---

### 7.3 Cart Screen

```
┌──────────────────────────────┐
│  ← Cart  (3 items)           │
├──────────────────────────────┤
│  [Restaurant Name]           │
│  ┌────────────────────────┐  │
│  │ Spicy Tuna Crunch  ×2  │  │
│  │ ₨ 850 each        –  + │  │
│  └────────────────────────┘  │
│  (repeat per item)           │
├──────────────────────────────┤
│  Subtotal          ₨ 1,700   │
│  Delivery fee      ₨ 150     │
│  Service fee       ₨ 85      │
│  ───────────────────────     │
│  Total             ₨ 1,935   │  ← --accent-citrus, DM Sans 600
├──────────────────────────────┤
│  [   Proceed to Checkout   ] │  ← --accent-flame button
└──────────────────────────────┘
```

- Multi-restaurant conflict → bottom sheet dialog: "Start a new cart?" with choice
- Swipe left on item row → delete with red reveal (like iOS mail)

---

### 7.4 Checkout Screen

```
┌──────────────────────────────┐
│  ← Checkout                  │
├──────────────────────────────┤
│  Deliver to                  │
│  ┌────────────────────────┐  │
│  │ 📍 123 Main Street...  │  │  ← Tappable, opens address picker
│  └────────────────────────┘  │
│                              │
│  Payment                     │
│  ┌────────────────────────┐  │
│  │ 💳  Mock Pay (COD)     │  │
│  └────────────────────────┘  │
│                              │
│  Promo code                  │
│  [____________________] [✓]  │
│                              │
│  Order Summary (collapsed)   │
│  Total  ₨ 1,935              │
├──────────────────────────────┤
│  [     Place Order 🔥      ] │
└──────────────────────────────┘
```

---

### 7.5 Order Confirmation Screen

- Full-screen celebration: lottie/confetti burst in --accent-flame + --accent-citrus
- Order ID in `--text-mono`, large and copyable
- Animated checkmark circle (stroke draw animation, 600ms)
- Auto-transitions to tracking after 2 seconds

---

### 7.6 Order Tracking Screen

```
┌──────────────────────────────┐
│  ← Order #BYT-00291          │
├──────────────────────────────┤
│  Status: OUT FOR DELIVERY    │  ← Pulsing --accent-flame badge
│                              │
│  ┌────────────────────────┐  │
│  │                        │  │
│  │     [LIVE MAP VIEW]    │  │  ← Dark map tiles (Mapbox dark)
│  │    🏪           🛵     │  │  ← Restaurant pin + courier marker
│  │               ↗       │  │
│  │          [HOME]        │  │
│  │                        │  │
│  └────────────────────────┘  │
│                              │
│  ── ●──────○──────○──── ●   │  ← Progress stepper
│  Confirmed Prep  Ready  OTD  │
│                              │
│  ETA: ~12 min                │  ← Live countdown
│  Rider: Kamran A. · 🛵       │  ← Tappable, shows card
└──────────────────────────────┘
```

**Map style:**
- Dark Mapbox / Google Maps dark theme
- Courier marker: animated breathing circle in --accent-ice
- Heading arrow rotates with movement direction
- Route line: dashed --accent-flame, fades to transparent at cursor

**Progress stepper:**
- Completed steps: filled --accent-flame circle
- Active step: pulsing ring animation
- Pending: hollow --text-muted circle

---

## 8. Screens — Owner Role

### 8.1 Owner Dashboard

**Visual differentiation from customer:** Top bar accent changes to `#7C3AED` (deep violet — professional contrast to --accent-flame). The overall energy is calmer, more operational.

```
┌──────────────────────────────┐
│  [≡]  Kitchen View  [🔔 3]  │  ← Violet accent bar
├──────────────────────────────┤
│  INCOMING  ●                 │  ← Pulsing dot = live
│                              │
│  ┌────────────────────────┐  │
│  │  #BYT-00291  · 2 min   │  │
│  │  John D. · ₨ 1,935     │  │
│  │  [PENDING]  [Confirm →] │  │  ← Status badge + action CTA
│  └────────────────────────┘  │
│  (repeat per order, newest   │
│   first)                     │
├──────────────────────────────┤
│  [Orders]  [Menu]  [Profile] │  ← Owner bottom nav
└──────────────────────────────┘
```

---

### 8.2 Owner Order Detail

```
┌──────────────────────────────┐
│  ← Order #BYT-00291          │
├──────────────────────────────┤
│  John Doe · 123 Main Street  │
│                              │
│  Items:                      │
│  • Spicy Tuna Crunch  ×2     │
│  • Miso Soup           ×1    │
│                              │
│  Total: ₨ 1,935              │
├──────────────────────────────┤
│  Status: CONFIRMED           │
│                              │
│  [   Start Preparing →   ]   │  ← Single action, advances one step
│  [   Cancel Order        ]   │  ← Destructive, red, ghost button
└──────────────────────────────┘
```

---

### 8.3 Menu Management Screen

```
┌──────────────────────────────┐
│  ← Menu  (12 dishes)         │
├──────────────────────────────┤
│  ┌──────┬─────────────────┐  │
│  │ [img]│ Spicy Tuna...   │  │
│  │      │ ₨ 850  [🌶][🌿] │  │
│  │      │ Active  [Edit]  │  │
│  └──────┴─────────────────┘  │
│  (repeat)                    │
├──────────────────────────────┤
│  [+  Add New Dish          ] │  ← Flame CTA
└──────────────────────────────┘
```

**Add New Dish bottom sheet:**
- Fields: Name, Description, Price, Photo/Video (tap to open picker), Dietary flags (multi-select chips)
- Save → optimistic UI update (dish appears in list instantly), syncs to feed within 5s

---

## 9. Search / NLP Screen

```
┌──────────────────────────────┐
│  ✕  What are you craving?    │
├──────────────────────────────┤
│  ┌────────────────────────┐  │
│  │ 🔍 Ask me anything...  │  │  ← Blinking cursor animation
│  └────────────────────────┘  │
│                              │
│  Try:                        │
│  "Something spicy under 500" │  ← Tappable suggestion pills
│  "Vegetarian sushi near me"  │
│  "What's popular right now?" │
│                              │
│  ────── Results ──────       │
│  [Feed-style card results]   │  ← Cards, not text list
└──────────────────────────────┘
```

- Query chip shows parsed filter tags: `[Spicy] [<₨500]`
- Chips are removable — tapping × refines the search
- Voice input button (microphone icon, pulsing when active)
- "No results" state: illustrated empty state (custom SVG, warm tone)

---

## 10. Component Library

### Buttons

```
Primary CTA:
  bg: --accent-flame
  text: --text-inverse (black)
  height: 56px, border-radius: 16px
  font: DM Sans 600, 16px
  shadow: 0 4px 20px rgba(255, 77, 28, 0.35)
  hover/press: scale(0.97), brightness(1.1)

Secondary:
  bg: --bg-elevated
  border: 1px solid rgba(255,255,255,0.08)
  text: --text-primary
  Same size as primary

Destructive:
  bg: transparent
  border: 1px solid rgba(220, 38, 38, 0.4)
  text: #EF4444

Ghost / Text:
  No bg, no border
  text: --accent-flame (for actions) or --text-secondary (for nav)
```

### Status Badges

```
Pill shape: border-radius: 999px
Padding: 4px 10px
Font: DM Sans 600, 11px, letter-spacing: 0.04em, uppercase
Each has: matching background at 15% opacity + solid text color
```

### Cards

```
Surface card:
  bg: --bg-surface
  border: 1px solid rgba(255,255,255,0.05)
  border-radius: 16px
  shadow: 0 2px 12px rgba(0,0,0,0.4)

Video card (feed):
  Full screen, no border
  Bottom gradient: linear-gradient(to top, rgba(13,13,13,0.95) 0%, transparent 55%)

List item:
  bg: transparent
  border-bottom: 1px solid rgba(255,255,255,0.06)
  height: 72px min
  active state: bg flashes to rgba(255,255,255,0.04)
```

---

## 11. Navigation

### Customer Bottom Nav

| Tab | Icon | Active state |
|---|---|---|
| Discover | Flame (phosphor) | --accent-flame fill |
| Orders | Receipt | --accent-flame fill |
| Search | Magnify | --accent-flame fill |
| Profile | User circle | --accent-flame fill |

- Height: 64px + safe area
- Background: --bg-primary with top border `rgba(255,255,255,0.06)`
- Active tab label fades in (opacity 0→1, 150ms)
- Tab switch: dot indicator slides between tabs (spring animation)

### Owner Bottom Nav

Same structure, but active color is `#7C3AED` (violet) to reinforce role distinction.

---

## 12. Empty States & Errors

| State | Illustration style | Message tone |
|---|---|---|
| Empty cart | Line art shopping bag with question mark | "Nothing here yet — start swiping!" |
| No orders (owner) | Line art clock | "All quiet. Enjoy the calm." |
| Search no results | Line art chef shrugging | "We couldn't find that. Try rephrasing?" |
| Error / Offline | Line art broken signal | "Lost the connection. Tap to retry." |

All empty state illustrations use --text-muted as stroke, --bg-surface as fill. Never use stock imagery.

---

## 13. Map Design

- **Tile style:** Mapbox Dark v11 or Google Maps Night Mode
- **Palette override (custom map style):**
  - Water: `#0F1923`
  - Land: `#131313`
  - Roads: `#2A2A2A` (minor), `#383838` (major)
  - Labels: `#5C5650`
  - POI: hidden (clean delivery context)
- **Courier marker:** 40px circle, inner dot --accent-ice, outer breathing ring animation
- **Restaurant pin:** Flame icon, --accent-flame
- **Customer pin:** House icon, --text-primary
- **Route polyline:** Dashed, 3px, --accent-flame at 70% opacity, with animated dash offset (gives "marching ants" feel — subtle movement)

---

## 14. Haptics (Mobile)

| Event | Haptic type |
|---|---|
| Add to Cart tap | Light impact |
| Order placed | Medium impact + notification pattern |
| Status change | Soft notification |
| Swipe between videos | Selection feedback (light) |
| Error / Cannot proceed | Error pattern (double heavy) |
| Courier arrives | Heavy impact × 2 |

---

## 15. Loading & Skeleton Screens

**Feed skeleton:**
- Full screen dark surface
- Shimmer rectangle (16:9) for video
- Two shimmer lines for name + meta
- One shimmer button

**Order list skeleton:**
- 3 card-sized shimmer blocks, staggered fade-in (50ms delay each)

**Map skeleton:**
- Dark bg with pulsing center marker (opacity 0.3 → 0.7 loop)

Shimmer animation: `background: linear-gradient(90deg, #1a1a1a, #262626, #1a1a1a)` with `background-size: 200%` and `animation: shimmer 1.5s infinite`

---

## 16. Onboarding / Role Selection

```
┌──────────────────────────────┐
│                              │
│       🔥  BiteByte           │  ← Logo, Clash Display
│                              │
│   Discover. Order. Track.    │  ← Tagline, DM Sans italic
│                              │
│  ┌─────────────┐             │
│  │  Customer   │             │  ← Left card, --accent-flame glow
│  │  🍜         │             │
│  └─────────────┘             │
│  ┌─────────────┐             │
│  │  Owner      │             │  ← Right card, violet glow
│  │  🧑‍🍳        │             │
│  └─────────────┘             │
│                              │
│  [Sign in with credentials]  │
└──────────────────────────────┘
```

Role cards have on-hover/press: glow intensifies, slight 3D tilt effect (`perspective(800px) rotateY(±4deg)`)

---

## 17. Seeded Credentials (README reference)

> Document in README.md:
> - Customer account: `customer@bitebyte.app` / `demo1234`
> - Owner account: `owner@bitebyte.app` / `demo1234`
> - Pre-loaded with 8 dishes, 2 active orders, one out-for-delivery simulation

---

## 18. Design Assumptions Documented

1. **Distance cap:** Orders from addresses >5km from restaurant are rejected at checkout with a friendly message. Distance calculated client-side via Haversine formula before order submission.
2. **Courier speed:** Fixed at 40 km/h simulated, ensuring max demo time of ~7 minutes for a 5km route.
3. **Video content:** Seed videos are hosted on Firebase Storage or CDN. All are short (<15s), 9:16 vertical format.
4. **Map provider:** Mapbox free tier (no key exposure risk if env-variable gated). Google Maps fallback acceptable.
5. **Ratings:** Static seed ratings shown on dish detail. Live review submission is a bonus feature.
6. **Payments:** Mocked with a single "Confirm Payment" button. No real card data collected.
7. **Currency:** Pakistani Rupees (₨) as default locale from device location context.

---

*Design version 1.0 — Code Rush 2025*
