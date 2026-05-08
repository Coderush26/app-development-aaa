import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/snackbar.dart';
import '../../models/order.dart';
import '../../providers/auth_provider.dart';

/// Modal bottom sheet to leave a review for the restaurant that fulfilled
/// this order. Saves under restaurants/{rid}/reviews/{auto-id} -- rules
/// already allow signed-in users to create reviews.
class LeaveReviewSheet extends ConsumerStatefulWidget {
  final FoodOrder order;
  const LeaveReviewSheet({super.key, required this.order});

  @override
  ConsumerState<LeaveReviewSheet> createState() => _LeaveReviewSheetState();
}

class _LeaveReviewSheetState extends ConsumerState<LeaveReviewSheet> {
  int _rating = 0;
  final _commentCtl = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _commentCtl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_rating == 0) {
      showSnack(context, 'Tap a star first.', error: true);
      return;
    }
    final user = ref.read(appUserProvider).asData?.value;
    if (user == null) return;
    setState(() => _busy = true);
    try {
      await FirebaseFirestore.instance
          .collection('restaurants/${widget.order.restaurantId}/reviews')
          .add({
        'customerId': user.uid,
        'customerName': user.name,
        'orderId': widget.order.id,
        'rating': _rating,
        'comment': _commentCtl.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      Navigator.of(context).pop(true);
      showSnack(context, 'Thanks for the review!');
    } catch (e) {
      if (!mounted) return;
      showSnack(context, 'Could not save: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final restaurantName = widget.order.restaurantName ?? 'this restaurant';
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              'How was $restaurantName?',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Your rating helps other customers discover great food.',
              style: TextStyle(
                fontSize: 13,
                color: scheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int i = 1; i <= 5; i++)
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _rating = i);
                    },
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(
                        i <= _rating
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 44,
                        color:
                            i <= _rating ? const Color(0xFFFFB830) : scheme.outline,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _commentCtl,
              maxLines: 3,
              maxLength: 280,
              decoration: const InputDecoration(
                labelText: 'Comment (optional)',
                hintText: 'What stood out?',
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(Colors.white),
                      ),
                    )
                  : const Text('Submit review'),
            ),
          ],
        ),
      ),
    );
  }
}
