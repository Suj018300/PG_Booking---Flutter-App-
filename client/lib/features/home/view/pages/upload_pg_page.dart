import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/providers/current_user_notifier.dart';
import '../../../../core/providers/rooms_notifier.dart';
import '../../repositories/home_remote_repository.dart';
import '../../repositories/home_repository.dart';
import '../../repositories/upload_repository.dart';

class UploadPgPage extends ConsumerStatefulWidget {
  const UploadPgPage({super.key});

  @override
  ConsumerState<UploadPgPage> createState() => _UploadPgPageState();
}

class _UploadPgPageState extends ConsumerState<UploadPgPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtr = TextEditingController();
  final _descCtr = TextEditingController();
  final _addressCtr = TextEditingController();
  final _priceCtr = TextEditingController();
  final _capacityCtr = TextEditingController();
  final _totalAreaCtr = TextEditingController();

  String _selectedCity = 'Bangalore';

  File? _photo1;
  File? _photo2;
  File? _photo3;
  File? _video;

  bool _submitting = false;
  String? _error;

  final _repo = UploadRepositoryDio();
  final ImagePicker _picker = ImagePicker();

  static const ALLOWED_CITIES = [
    "Bangalore",
    "Hyderabad",
    "Chennai",
    "Pune",
    "Mumbai",
    "Delhi",
  ];

  Future<void> _pickImage(int slot) async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (picked == null) return;
      setState(() {
        final file = File(picked.path);
        if (slot == 1) _photo1 = file;
        if (slot == 2) _photo2 = file;
        if (slot == 3) _photo3 = file;
      });
    } catch (e) {
      debugPrint('Image pick error: $e');
    }
  }

  Future<void> _pickVideo() async {
    try {
      final picked = await _picker.pickVideo(source: ImageSource.gallery);
      if (picked == null) return;
      setState(() => _video = File(picked.path));
    } catch (e) {
      debugPrint('Video pick error: $e');
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_photo1 == null) {
      setState(() => _error = 'Please select the primary photo (photo 1).');
      return;
    }

    final token = ref.read(currentUserNotifierProvider)?.token;
    if (token == null || token.isEmpty) {
      setState(() => _error = 'Authentication required. Please log in.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final room = await _repo.uploadRoom(
        token: token,
        title: _titleCtr.text.trim(),
        address: _addressCtr.text.trim(),
        city: _selectedCity,
        price: double.parse(_priceCtr.text.trim()),
        capacity: int.parse(_capacityCtr.text.trim()),
        description: _descCtr.text.trim(),
        totalArea: _totalAreaCtr.text.trim().isNotEmpty
            ? _totalAreaCtr.text.trim()
            : null,
        photo1: _photo1!,
        photo2: _photo2,
        photo3: _photo3,
        video: _video,
        onProgress: (sent, total) {
          debugPrint('Uploading: ${(sent / total * 100).toStringAsFixed(0)}%');
        },
      );

      ref.read(roomsProvider.notifier).addRoom(room);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('PG uploaded successfully')));
      Navigator.pop(context, true);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      setState(() => _submitting = false);
    }
  }

  @override
  void dispose() {
    _titleCtr.dispose();
    _descCtr.dispose();
    _addressCtr.dispose();
    _priceCtr.dispose();
    _capacityCtr.dispose();
    _totalAreaCtr.dispose();
    super.dispose();
  }

  Widget _imagePreview(File? f, int slot, String label) {
    return GestureDetector(
      onTap: () => _pickImage(slot),
      child: Container(
        width: 100,
        height: 80,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: Colors.grey[200],
        ),
        child: f == null
            ? Center(child: Text(label, textAlign: TextAlign.center))
            : ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(f, fit: BoxFit.cover),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('List a PG')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _titleCtr,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtr,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressCtr,
                decoration: const InputDecoration(labelText: 'Address'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _selectedCity,
                items: ALLOWED_CITIES
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) =>
                    setState(() => _selectedCity = v ?? ALLOWED_CITIES.first),
                decoration: const InputDecoration(labelText: 'City'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _priceCtr,
                decoration: const InputDecoration(labelText: 'Price (monthly)'),
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Required';
                  if (double.tryParse(v.trim()) == null)
                    return 'Enter valid number';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _capacityCtr,
                decoration: const InputDecoration(
                  labelText: 'Capacity (number of people)',
                ),
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Required';
                  if (int.tryParse(v.trim()) == null)
                    return 'Enter valid number';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _totalAreaCtr,
                decoration: const InputDecoration(
                  labelText: 'Total Area (e.g. 300 sqft)',
                ),
              ),
              const SizedBox(height: 16),
              const Text('Photos (Photo 1 is required)'),
              const SizedBox(height: 8),
              Row(
                children: [
                  _imagePreview(_photo1, 1, 'Photo 1'),
                  const SizedBox(width: 8),
                  _imagePreview(_photo2, 2, 'Photo 2'),
                  const SizedBox(width: 8),
                  _imagePreview(_photo3, 3, 'Photo 3'),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  ElevatedButton.icon(
                    onPressed: _pickVideo,
                    icon: const Icon(Icons.videocam),
                    label: const Text('Pick Video'),
                  ),
                  const SizedBox(width: 12),
                  if (_video != null) const Text('Video selected'),
                ],
              ),
              const SizedBox(height: 16),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Publish PG'),
                ),
              ),
              const SizedBox(height: 20),
              Center(
                child: Text(
                  'Tip: Use clear photos and accurate info for faster bookings',
                  style: TextStyle(color: Colors.grey[700]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
