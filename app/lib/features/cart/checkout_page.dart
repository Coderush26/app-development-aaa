import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/snackbar.dart';
import '../../models/app_user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../services/order_service.dart';
import '../../widgets/breakdown_row.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';
import 'order_confirmation_page.dart';

class CheckoutPage extends ConsumerStatefulWidget {
  const CheckoutPage({super.key});
  @override
  ConsumerState<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends ConsumerState<CheckoutPage> {
  bool _placing = false;

  Future<void> _placeOrder({
    required SavedAddress address,
    required String restaurantId,
  }) async {
    if (_placing) return;
    setState(() => _placing = true);
    try {
      final cart = ref.read(cartProvider);
      final orderId = await ref
          .read(orderServiceProvider)
          .placeOrder(
            restaurantId: restaurantId,
            dropoff: address.point,
            items: cart.items,
          );
      if (!mounted) return;
      // Wipe cart -- order is recorded.
      ref.read(cartProvider.notifier).clear();
      HapticFeedback.mediumImpact();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => OrderConfirmationPage(orderId: orderId),
        ),
      );
    } on OrderServiceException catch (e) {
      if (!mounted) return;
      // Show the firebase-functions code so the failure is diagnosable
      // (e.g. "[unauthenticated] Sign in required" vs "[not-found] ...").
      showSnack(
        context,
        'Order failed: ${e.code} — ${e.message}',
        error: true,
      );
    } catch (e) {
      if (!mounted) return;
      showSnack(context, 'Could not place order: $e', error: true);
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final user = ref.watch(appUserProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: cart.isEmpty
          ? const Center(child: Text('Cart is empty.'))
          : user.when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(error: e),
              data: (u) {
                if (u == null) {
                  return const Center(
                    child: Text('Please sign in again to checkout.'),
                  );
                }
                if (u.addresses.isEmpty) {
                  return const _NoAddressView();
                }
                final address = u.addresses.first;
                return _CheckoutBody(
                  customerName: u.name,
                  address: address,
                  restaurantName: cart.restaurantName ?? 'Restaurant',
                );
              },
            ),
      bottomNavigationBar: cart.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: user.when(
                  loading: () => const SizedBox(height: 52),
                  error: (e, _) => const SizedBox(height: 52),
                  data: (u) {
                    final canOrder = (u?.addresses.isNotEmpty ?? false) &&
                        cart.restaurantId != null;
                    return FilledButton.icon(
                      onPressed: canOrder && !_placing
                          ? () => _placeOrder(
                                address: u!.addresses.first,
                                restaurantId: cart.restaurantId!,
                              )
                          : null,
                      icon: _placing
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation(Colors.white),
                              ),
                            )
                          : const Icon(Icons.lock_outline_rounded),
                      label: Text(
                        _placing
                            ? 'Placing order…'
                            : 'Place order  •  ${money(cart.pricing.total)}',
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: _placing ? null : scheme.primary,
                      ),
                    );
                  },
                ),
              ),
            ),
    );
  }
}

class _CheckoutBody extends ConsumerWidget {
  final String customerName;
  final SavedAddress address;
  final String restaurantName;
  const _CheckoutBody({
    required this.customerName,
    required this.address,
    required this.restaurantName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        _SectionLabel('From'),
        _Card(child: Text(restaurantName,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
        const SizedBox(height: 16),

        _SectionLabel('Delivering to'),
        _Card(
          child: Row(
            children: [
              const Icon(Icons.location_on_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(address.label,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(
                      address.line ??
                          '${address.point.lat.toStringAsFixed(4)}, ${address.point.lng.toStringAsFixed(4)}',
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        _SectionLabel('Items (${cart.totalQty})'),
        _Card(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              for (final i in cart.items)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Text('${i.qty}×',
                          style:
                              const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(width: 8),
                      Expanded(child: Text(i.name)),
                      Text(money(i.lineTotal)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        _SectionLabel('Payment'),
        _Card(
          child: Row(
            children: [
              const Icon(Icons.credit_card_outlined),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Mock card  ••••  4242',
                  style:
                      TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                'simulated',
                style: TextStyle(
                  fontSize: 11,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        _SectionLabel('Summary'),
        _Card(child: BreakdownRows(breakdown: cart.pricing)),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 0, 0, 8),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          letterSpacing: 1,
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const _Card({
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline.withValues(alpha: 0.15)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: child,
    );
  }
}

class _NoAddressView extends StatelessWidget {
  const _NoAddressView();
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.location_off_outlined, size: 40),
            const SizedBox(height: 12),
            const Text(
              'No saved address',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Add an address to your profile to checkout. The seed script '
              'sets one for the demo customer; if it is missing, re-run seed.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
