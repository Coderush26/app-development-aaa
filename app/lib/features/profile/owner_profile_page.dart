import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/snackbar.dart';
import '../../models/restaurant.dart';
import '../../models/review.dart';
import '../../providers/auth_provider.dart';
import '../../providers/feed_provider.dart';
import '../../providers/reviews_provider.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';
import 'address_picker_page.dart';

class OwnerProfilePage extends ConsumerWidget {
  const OwnerProfilePage({super.key});

  Future<void> _editLocation(
    BuildContext context,
    WidgetRef ref,
    Restaurant rest,
  ) async {
    final picked = await Navigator.of(context).push<PickedAddress>(
      MaterialPageRoute(
        builder: (_) => AddressPickerPage(
          initial: rest.location,
          initialLabel: rest.name,
          title: 'Edit restaurant location',
        ),
      ),
    );
    if (picked == null) return;
    try {
      await FirebaseFirestore.instance.doc('restaurants/${rest.id}').update({
        'location': picked.point.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (!context.mounted) return;
      showSnack(context, 'Restaurant location updated');
    } catch (e) {
      if (!context.mounted) return;
      showSnack(context, 'Could not save: $e', error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(appUserProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: userAsync.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e),
        data: (user) {
          if (user == null) return const Center(child: Text('Not signed in.'));
          final restAsync = user.restaurantId == null
              ? const AsyncValue<Restaurant?>.data(null)
              : ref.watch(restaurantProvider(user.restaurantId!));
          return restAsync.when(
            loading: () => const LoadingView(),
            error: (e, _) => ErrorView(error: e),
            data: (rest) => ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                _Section(
                  title: 'Account',
                  child: _Row(
                    icon: Icons.person_outline,
                    title: user.name,
                    subtitle: 'Restaurant Owner',
                  ),
                ),
                const SizedBox(height: 12),
                _Section(
                  title: 'Restaurant',
                  child: rest == null
                      ? const _Row(
                          icon: Icons.storefront_outlined,
                          title: 'No restaurant linked',
                          subtitle: 'Contact support',
                        )
                      : _Row(
                          icon: Icons.storefront_outlined,
                          title: rest.name,
                          subtitle: rest.description ?? '',
                        ),
                ),
                const SizedBox(height: 12),
                _Section(
                  title: 'Pickup location',
                  child: rest == null
                      ? const _Row(
                          icon: Icons.location_on_outlined,
                          title: '—',
                        )
                      : _Row(
                          icon: Icons.location_on_outlined,
                          title:
                              '${rest.location.lat.toStringAsFixed(5)}, '
                              '${rest.location.lng.toStringAsFixed(5)}',
                          subtitle:
                              'Used as the pickup point on every delivery',
                          trailing: TextButton.icon(
                            onPressed: () =>
                                _editLocation(context, ref, rest),
                            icon: const Icon(Icons.edit, size: 16),
                            label: const Text('Edit'),
                          ),
                        ),
                ),
                const SizedBox(height: 12),
                if (rest != null)
                  _Section(
                    title: 'Customer ratings',
                    child: _OwnerRatings(restaurantId: rest.id),
                  ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: () =>
                      ref.read(authServiceProvider).signOut(),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Sign out'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;
  const _Section({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 0, 0, 8),
          child: Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 1,
              fontWeight: FontWeight.w800,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border.all(color: scheme.outline.withValues(alpha: 0.18)),
            borderRadius: BorderRadius.circular(14),
          ),
          child: child,
        ),
      ],
    );
  }
}

class _OwnerRatings extends ConsumerWidget {
  final String restaurantId;
  const _OwnerRatings({required this.restaurantId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final summary = ref.watch(restaurantRatingProvider(restaurantId));
    final reviewsAsync = ref.watch(restaurantReviewsProvider(restaurantId));
    final reviews = reviewsAsync.asData?.value ?? const <Review>[];

    if (summary.count == 0) {
      return Row(
        children: [
          Icon(Icons.star_outline_rounded, color: scheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'No ratings yet',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  'Customers rate the restaurant after delivery.',
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.star_rounded, color: Color(0xFFFFB830), size: 28),
            const SizedBox(width: 6),
            Text(
              summary.average.toStringAsFixed(1),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '· ${summary.count} review${summary.count == 1 ? "" : "s"}',
              style: TextStyle(
                fontSize: 13,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        for (final r in reviews.take(5)) _OwnerReviewCard(review: r),
      ],
    );
  }
}

class _OwnerReviewCard extends StatelessWidget {
  final Review review;
  const _OwnerReviewCard({required this.review});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        border: Border.all(color: scheme.outline),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: scheme.primaryContainer,
                child: Text(
                  review.customerName.isNotEmpty
                      ? review.customerName[0].toUpperCase()
                      : '?',
                  style: TextStyle(
                    color: scheme.onPrimaryContainer,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                review.customerName,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              for (int i = 1; i <= 5; i++)
                Icon(
                  i <= review.rating
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: 13,
                  color: i <= review.rating
                      ? const Color(0xFFFFB830)
                      : scheme.outline,
                ),
            ],
          ),
          if (review.comment.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              review.comment,
              style: TextStyle(
                fontSize: 13,
                color: scheme.onSurface,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  const _Row({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, color: scheme.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              // ignore: use_null_aware_elements
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        // ignore: use_null_aware_elements
        if (trailing != null) trailing!,
      ],
    );
  }
}
