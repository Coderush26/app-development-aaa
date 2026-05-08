import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/snackbar.dart';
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

class AddDishPage extends ConsumerStatefulWidget {
  const AddDishPage({super.key});
  @override
  ConsumerState<AddDishPage> createState() => _AddDishPageState();
}

class _AddDishPageState extends ConsumerState<AddDishPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _description = TextEditingController();
  final _videoUrl = TextEditingController();

  String? _cuisine;
  final Set<String> _dietary = {};
  bool _spicy = false;
  bool _saving = false;
  double? _uploadProgress;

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
      await col.add({
        'restaurantId': user.restaurantId,
        'name': _name.text.trim(),
        'description': _description.text.trim(),
        'price': priceValue,
        'videoUrl': _videoUrl.text.trim(),
        'cuisine': _cuisine ?? '',
        'dietary': _dietary.toList(),
        'spicy': _spicy,
        'popular': false,
        'orderCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      showSnack(context, 'Dish added');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      showSnack(context, 'Could not save: $e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('New dish'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            // Video pick / URL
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
