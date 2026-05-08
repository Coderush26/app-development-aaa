import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/snackbar.dart';
import '../../models/dish.dart';
import '../../providers/auth_provider.dart';
import '../../providers/upload_provider.dart';

const _cuisineOptions = [
  'pakistani',
  'indian',
  'desi',
  'japanese',
  'chinese',
  'italian',
  'mexican',
  'american',
  'fast_food',
];

const _dietaryOptions = [
  'vegetarian',
  'vegan',
  'gluten_free',
  'halal',
  'keto',
  'dairy_free',
];

/// Doubles as the "edit dish" page: pass [dishToEdit] to prefill the form
/// and update the existing doc instead of creating a new one.
class AddDishPage extends ConsumerStatefulWidget {
  final Dish? dishToEdit;
  const AddDishPage({super.key, this.dishToEdit});
  @override
  ConsumerState<AddDishPage> createState() => _AddDishPageState();
}

class _AddDishPageState extends ConsumerState<AddDishPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _description;
  late final TextEditingController _videoUrl;

  String? _cuisine;
  late final Set<String> _dietary;
  late bool _spicy;
  bool _saving = false;
  double? _uploadProgress;

  bool get _isEditing => widget.dishToEdit != null;

  @override
  void initState() {
    super.initState();
    final d = widget.dishToEdit;
    _name = TextEditingController(text: d?.name ?? '');
    _price = TextEditingController(
      text: d == null ? '' : (d.price % 1 == 0 ? d.price.toInt().toString() : d.price.toString()),
    );
    _description = TextEditingController(text: d?.description ?? '');
    _videoUrl = TextEditingController(text: d?.videoUrl ?? '');
    _cuisine = d?.cuisine.isNotEmpty == true ? d!.cuisine : null;
    _dietary = {...?d?.dietary};
    _spicy = d?.spicy ?? false;
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _description.dispose();
    _videoUrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndUpload() async {
    if (_saving) return;
    try {
      final file = await ImagePicker().pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(seconds: 30),
      );
      if (file == null) return;
      setState(() => _uploadProgress = 0);
      final url = await ref.read(uploadServiceProvider).uploadDishVideo(
            File(file.path),
            onProgress: (p) {
              if (mounted) setState(() => _uploadProgress = p);
            },
          );
      if (!mounted) return;
      _videoUrl.text = url;
      setState(() => _uploadProgress = null);
      showSnack(context, 'Video uploaded');
    } catch (e) {
      if (!mounted) return;
      setState(() => _uploadProgress = null);
      showSnack(context, 'Upload failed: $e', error: true);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;
    final user = ref.read(appUserProvider).asData?.value;
    if (user == null || !user.isOwner || user.restaurantId == null) {
      showSnack(context, 'Owner profile not loaded', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      final priceValue = double.parse(_price.text.trim());
      final col = FirebaseFirestore.instance
          .collection('restaurants/${user.restaurantId}/dishes');
      final base = <String, Object?>{
        'restaurantId': user.restaurantId,
        'name': _name.text.trim(),
        'description': _description.text.trim(),
        'price': priceValue,
        'videoUrl': _videoUrl.text.trim(),
        'cuisine': _cuisine ?? '',
        'dietary': _dietary.toList(),
        'spicy': _spicy,
      };
      if (_isEditing) {
        // Don't reset orderCount or popular flags when editing.
        await col.doc(widget.dishToEdit!.id).update({
          ...base,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        await col.add({
          ...base,
          'popular': false,
          'orderCount': 0,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      showSnack(context, _isEditing ? 'Dish updated' : 'Dish added');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      showSnack(context, 'Could not save: $e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmDelete() async {
    if (!_isEditing) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this dish?'),
        content: const Text(
          'It will disappear from your menu and the customer feed. Past orders that include it stay intact.',
        ),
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
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    final user = ref.read(appUserProvider).asData?.value;
    if (user == null || user.restaurantId == null) return;
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance
          .doc('restaurants/${user.restaurantId}/dishes/${widget.dishToEdit!.id}')
          .delete();
      if (!mounted) return;
      showSnack(context, 'Dish deleted');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      showSnack(context, 'Could not delete: $e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit dish' : 'New dish'),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Delete',
              onPressed: _saving ? null : _confirmDelete,
              icon: const Icon(Icons.delete_outline),
              color: scheme.error,
            ),
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_isEditing ? 'Save' : 'Add'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: scheme.surface,
                border: Border.all(color: scheme.outline.withValues(alpha: 0.18)),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'VIDEO',
                    style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed:
                        _uploadProgress != null ? null : _pickAndUpload,
                    icon: _uploadProgress == null
                        ? const Icon(Icons.video_library_outlined)
                        : const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                    label: Text(
                      _uploadProgress == null
                          ? 'Pick & upload from gallery'
                          : 'Uploading… ${(_uploadProgress! * 100).round()}%',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _videoUrl,
                    decoration: const InputDecoration(
                      labelText: 'Or paste a public URL',
                      hintText: 'https://…/clip.mp4',
                    ),
                    validator: (v) {
                      final s = (v ?? '').trim();
                      if (s.isEmpty) return 'Pick a video or paste a URL.';
                      if (!s.startsWith('http')) {
                        return 'Must be a valid URL.';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Dish name *'),
              textInputAction: TextInputAction.next,
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Required.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _price,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              decoration: const InputDecoration(labelText: 'Price (Rs) *'),
              validator: (v) {
                final s = (v ?? '').trim();
                final n = double.tryParse(s);
                if (n == null || n <= 0) return 'Enter a positive number.';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _cuisine,
              decoration: const InputDecoration(labelText: 'Cuisine'),
              items: [
                for (final c in _cuisineOptions)
                  DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (v) => setState(() => _cuisine = v),
            ),
            const SizedBox(height: 16),
            Text(
              'Dietary tags',
              style: TextStyle(
                fontSize: 12,
                letterSpacing: 0.5,
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final d in _dietaryOptions)
                  FilterChip(
                    label: Text(d.replaceAll('_', '-')),
                    selected: _dietary.contains(d),
                    onSelected: (v) {
                      setState(() {
                        if (v) {
                          _dietary.add(d);
                        } else {
                          _dietary.remove(d);
                        }
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Spicy'),
              value: _spicy,
              onChanged: (v) => setState(() => _spicy = v),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
