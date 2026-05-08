# Dish Videos

Drop 6 short MP4 clips here named `d1.mp4` through `d6.mp4`. The seed script
references these as `videoUrl: 'assets/videos/d1.mp4'` etc.

## Where to get free food clips (no account)
- **Pixabay** — https://pixabay.com/videos/search/food/ → Free download → 480p MP4
- **Pexels** — https://www.pexels.com/search/videos/food/

## Constraints
- Keep each clip **under 6 MB** (≤ 15 s, 480p, H.264 baseline + AAC). Six clips × 6 MB = 36 MB which keeps the APK under the 80 MB sweet spot.
- Vertical (9:16) clips look best in the feed; horizontal still works (letterboxed).

## Alternative: public URLs
If you'd rather host videos on a CDN (Pixabay direct CDN, Cloudinary free tier, Supabase Storage), set `videoUrl` to the full `https://...mp4` link in the seed script. The `DishVideoTile` widget auto-detects URL vs asset path.
