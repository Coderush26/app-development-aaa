import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/snackbar.dart';
import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';
import 'address_picker_page.dart';

class CustomerProfilePage extends ConsumerWidget {
  const CustomerProfilePage({super.key});

  Future<void> _editAddress(
    BuildContext context,
    WidgetRef ref,
    AppUser user,
  ) async {
    final current = user.addresses.isNotEmpty ? user.addresses.first : null;
    final picked = await Navigator.of(context).push<PickedAddress>(
      MaterialPageRoute(
        builder: (_) => AddressPickerPage(
          initial: current?.point,
          initialLabel: current?.label ?? 'Home',
          title: 'Edit delivery address',
        ),
      ),
    );
    if (picked == null) return;
    try {
      // Customers can update their own user doc; rules already allow this
      // as long as role + restaurantId stay unchanged.
      await FirebaseFirestore.instance.doc('users/${user.uid}').update({
        'addresses': [
          {
            'label': picked.label,
            'point': picked.point.toMap(),
          },
        ],
      });
      if (!context.mounted) return;
      showSnack(context, 'Address updated');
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
          final addr =
              user.addresses.isNotEmpty ? user.addresses.first : null;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              _Section(
                title: 'Account',
                child: _Row(
                  icon: Icons.person_outline,
                  title: user.name,
                  subtitle: 'Customer',
                ),
              ),
              const SizedBox(height: 12),
              _Section(
                title: 'Delivery address',
                child: _Row(
                  icon: Icons.location_on_outlined,
                  title: addr?.label ?? 'No address yet',
                  subtitle: addr == null
                      ? 'Tap edit to set one'
                      : '${addr.point.lat.toStringAsFixed(5)}, '
                          '${addr.point.lng.toStringAsFixed(5)}',
                  trailing: TextButton.icon(
                    onPressed: () => _editAddress(context, ref, user),
                    icon: const Icon(Icons.edit, size: 16),
                    label: const Text('Edit'),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: () => ref.read(authServiceProvider).signOut(),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Sign out'),
              ),
            ],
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
              if (subtitle != null) ...[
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
