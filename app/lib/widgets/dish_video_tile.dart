import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../core/constants.dart';
import '../core/format.dart';
import '../models/dish.dart';

/// Full-screen vertical video tile for the discovery feed.
///
/// Memory contract:
///   - Each tile owns at most one VideoPlayerController.
///   - The controller is initialised lazily (first time the tile becomes
///     active, visible, or pre-warmed by a neighbouring page) and disposed
///     in [dispose].
///   - Audio plays only when the tile is BOTH active and visible.
///   - If the URL isn't a playable network URL (placeholder or empty), we
///     render a branded gradient placeholder instead of crashing.
///
/// Pre-warming:
///   The FeedPage passes [prewarm: true] for the page directly after the
///   active one, so its video buffers in the background and starts
///   instantly when the user swipes. This is how Instagram / TikTok hide
///   network latency.
class DishVideoTile extends StatefulWidget {
  final Dish dish;
  final bool isActive;
  final bool prewarm;
  final VoidCallback onTap;
  final VoidCallback onAddToCart;
  final bool autoMute;

  const DishVideoTile({
    super.key,
    required this.dish,
    required this.isActive,
    required this.onTap,
    required this.onAddToCart,
    this.prewarm = false,
    this.autoMute = false,
  });

  @override
  State<DishVideoTile> createState() => _DishVideoTileState();
}

class _DishVideoTileState extends State<DishVideoTile> {
  VideoPlayerController? _controller;
  bool _initialising = false;
  bool _initFailed = false;
  bool _visible = false;

  bool get _playable => widget.dish.hasPlayableVideo;

  @override
  void initState() {
    super.initState();
    if (_playable && (widget.isActive || widget.prewarm)) {
      _ensureController();
    }
  }

  @override
  void didUpdateWidget(covariant DishVideoTile old) {
    super.didUpdateWidget(old);
    if (widget.dish.id != old.dish.id ||
        widget.dish.videoUrl != old.dish.videoUrl) {
      _disposeController();
      _initFailed = false;
      if (_playable && (widget.isActive || widget.prewarm || _visible)) {
        _ensureController();
      }
      return;
    }
    if (widget.prewarm && _controller == null && !_initialising && _playable && !_initFailed) {
      _ensureController();
    }
    if (widget.isActive != old.isActive) {
      _applyPlayState();
    }
  }

  Future<void> _ensureController() async {
    if (_controller != null || _initialising || _initFailed || !_playable) {
      return;
    }
    _initialising = true;
    final c = VideoPlayerController.networkUrl(Uri.parse(widget.dish.videoUrl));
    _controller = c;
    try {
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        _controller = null;
        return;
      }
      c.setLooping(true);
      // Pre-warmed but not active: start muted-paused at 0 so the first
      // frame is decoded and ready to render instantly on swipe.
      c.setVolume(0);
      _applyPlayState();
      setState(() {});
    } catch (e, st) {
      // I9 fix: log the actual cause so codec / network / 403 issues are
      // diagnosable in field testing instead of a silent placeholder.
      debugPrint(
          'VideoPlayer init failed for dish ${widget.dish.id} '
          '(${widget.dish.videoUrl}): $e\n$st');
      if (mounted) setState(() => _initFailed = true);
      await c.dispose();
      _controller = null;
    } finally {
      _initialising = false;
    }
  }

  void _applyPlayState() {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    final shouldPlay = widget.isActive && _visible;
    if (shouldPlay) {
      c.setVolume(widget.autoMute ? 0 : 1);
      c.play();
    } else {
      c.setVolume(0);
      c.pause();
    }
  }

  void _onVisibilityChanged(VisibilityInfo info) {
    final visible = info.visibleFraction >= K.videoVisibleFraction;
    if (visible == _visible) return;
    _visible = visible;
    if (visible && _controller == null && _playable && !_initFailed) {
      _ensureController();
      return;
    }
    _applyPlayState();
  }

  void _disposeController() {
    final c = _controller;
    _controller = null;
    if (c != null) {
      c.pause();
      c.dispose();
    }
  }

  @override
  void dispose() {
    _disposeController();
    super.dispose();
  }

  // ------------------------------------------------------------------
  // UI
  // ------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final dish = widget.dish;
    final size = MediaQuery.sizeOf(context);

    return VisibilityDetector(
      key: ValueKey('dish-tile-${dish.id}'),
      onVisibilityChanged: _onVisibilityChanged,
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: size.width,
          height: size.height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Layer 1: video OR placeholder gradient
              Positioned.fill(child: _videoLayer()),
              // Layer 2: bottom-aligned info card + Add-to-Cart
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _bottomOverlay(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _videoLayer() {
    final c = _controller;
    if (!_playable || _initFailed || c == null || !c.value.isInitialized) {
      return _Placeholder(
        dishName: widget.dish.name,
        message: !_playable
            ? 'Video coming soon'
            : _initFailed
                ? 'Video unavailable'
                : null,
      );
    }
    // Cover-fit the video.
    final aspect = c.value.aspectRatio;
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: aspect * 100,
          height: 100,
          child: VideoPlayer(c),
        ),
      ),
    );
  }

  Widget _bottomOverlay(BuildContext context) {
    final dish = widget.dish;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            Colors.black.withValues(alpha: 0.55),
            Colors.black.withValues(alpha: 0.85),
          ],
          stops: const [0, 0.35, 1.0],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                _Tag(text: dish.cuisine.isNotEmpty ? dish.cuisine.toUpperCase() : 'DISH'),
                if (dish.spicy) ...[
                  const SizedBox(width: 6),
                  const _Tag(text: 'SPICY', tone: _TagTone.hot),
                ],
                if (dish.popular) ...[
                  const SizedBox(width: 6),
                  const _Tag(text: 'POPULAR', tone: _TagTone.warm),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Text(
              dish.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              dish.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 14,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  money(dish.price),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: widget.onAddToCart,
                  icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                  label: const Text('Add to cart'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Placeholder
class _Placeholder extends StatelessWidget {
  final String dishName;
  final String? message;
  const _Placeholder({required this.dishName, this.message});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final letter = dishName.isNotEmpty ? dishName.characters.first : '•';
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primary,
            Color.lerp(scheme.primary, Colors.black, 0.55) ?? scheme.primary,
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Text(
                letter.toUpperCase(),
                style: const TextStyle(
                  fontSize: 42,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            // ignore: use_null_aware_elements
            if (message != null) ...[
              const SizedBox(height: 14),
              Text(
                message!,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Tag
enum _TagTone { neutral, hot, warm }

class _Tag extends StatelessWidget {
  final String text;
  final _TagTone tone;
  const _Tag({required this.text, this.tone = _TagTone.neutral});

  @override
  Widget build(BuildContext context) {
    Color bg;
    switch (tone) {
      case _TagTone.hot:
        bg = const Color(0xFFD62D6B);
        break;
      case _TagTone.warm:
        bg = const Color(0xFFE5783B);
        break;
      case _TagTone.neutral:
        bg = Colors.white.withValues(alpha: 0.22);
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}
