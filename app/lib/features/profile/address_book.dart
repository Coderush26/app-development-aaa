import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/snackbar.dart';
import '../../models/app_user.dart';
import 'address_picker_page.dart';

/// List of saved addresses for a customer. The FIRST address in
/// users/{uid}.addresses[] is treated as the default — used at checkout.
/// User can add new addresses, delete non-defaults, or promote any
/// address to default (which moves it to index 0).
class AddressBook extends ConsumerWidget {
  final AppUser user;
  const AddressBook({super.key, required this.user});

  Future<void> _addNew(BuildContext context, WidgetRef ref) async {
    final picked = await Navigator.of(context).push<PickedAddress>(
      MaterialPageRoute(
        builder: (_) => const AddressPickerPage(title: 'Add address'),
      ),
    );
    if (picked == null) return;
    final next = [
      ...user.addresses.map((a) => a.toMap()),
      {'label': picked.label, 'point': picked.point.toMap()},
    ];
    try {
      await FirebaseFirestore.instance
          .doc('users/${user.uid}')
          .update({'addresses': next});
      if (!context.mounted) return;
      showSnack(context, 'Address added');
    } catch (e) {
      if (!context.mounted) return;
      showSnack(context, 'Could not save: $e', error: true);
    }
  }

  Future<void> _makeDefault(
    BuildContext context,
    WidgetRef ref,
    int index,
  ) async {
    if (index == 0) return;
    final list = [...user.addresses];
    final picked = list.removeAt(index);
    list.insert(0, picked);
    try {
      await FirebaseFirestore.instance
          .doc('users/${user.uid}')
          .update({'addresses': list.map((a) => a.toMap()).toList()});
      if (!context.mounted) return;
      showSnack(context, '"${picked.label}" set as default');
    } catch (e) {
      if (!context.mounted) return;
      showSnack(context, 'Could not save: $e', error: true);
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    int index,
  ) async {
    if (user.addresses.length <= 1) {
      showSnack(context, 'You need at least one address.', error: true);
      return;
    }
    final addr = user.addresses[index];
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove "${addr.label}"?'),
        content: const Text('This won\'t affect orders already placed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    final list = [...user.addresses]..removeAt(index);
    try {
      await FirebaseFirestore.instance
          .doc('users/${user.uid}')
          .update({'addresses': list.map((a) => a.toMap()).toList()});
      if (!context.mounted) return;
      showSnack(context, 'Address removed');
    } catch (e) {
      if (!context.mounted) return;
      showSnack(context, 'Could not save: $e', error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < user.addresses.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _AddressRow(
              address: user.addresses[i],
              isDefault: i == 0,
              onMakeDefault: () => _makeDefault(context, ref, i),
              onDelete: () => _delete(context, ref, i),
            ),
          ),
        const SizedBox(height: 4),
        OutlinedButton.icon(
          onPressed: () => _addNew(context, ref),
          icon: const Icon(Icons.add_location_alt_outlined),
          label: const Text('Add another address'),
          style: OutlinedButton.styleFrom(
            foregroundColor: scheme.primary,
          ),
        ),
      ],
    );
  }
}

class _AddressRow extends StatelessWidget {
  final SavedAddress address;
  final bool isDefault;
  final VoidCallback onMakeDefault;
  final VoidCallback onDelete;
  const _AddressRow({
    required this.address,
    required this.isDefault,
    required this.onMakeDefault,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        border: Border.all(
          color: isDefault ? scheme.primary : scheme.outline,
          width: isDefault ? 1.4 : 1,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            isDefault ? Icons.star_rounded : Icons.location_on_outlined,
            color: isDefault ? scheme.primary : scheme.onSurfaceVariant,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        address.label,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isDefault) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'DEFAULT',
                          style: TextStyle(
                            fontSize: 9,
                            letterSpacing: 0.5,
                            fontWeight: FontWeight.w900,
                            color: scheme.onPrimary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${address.point.lat.toStringAsFixed(5)}, '
                  '${address.point.lng.toStringAsFixed(5)}',
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'More',
            icon: Icon(Icons.more_vert, color: scheme.onSurfaceVariant),
            onSelected: (v) {
              if (v == 'default') onMakeDefault();
              if (v == 'delete') onDelete();
            },
            itemBuilder: (_) => [
              if (!isDefault)
                const PopupMenuItem(
                  value: 'default',
                  child: ListTile(
                    leading: Icon(Icons.star_outline),
                    title: Text('Make default'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              const PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  leading: Icon(Icons.delete_outline, color: Colors.redAccent),
                  title: Text('Remove', style: TextStyle(color: Colors.redAccent)),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
