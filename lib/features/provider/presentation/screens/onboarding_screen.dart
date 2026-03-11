import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:vektorkit_pro/features/auth/application/auth_controller.dart';
import 'package:vektorkit_pro/features/provider/application/provider_controller.dart';
import 'package:vektorkit_pro/features/provider/application/provider_state.dart';
import 'package:vektorkit_pro/features/provider/domain/provider_profile.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _displayNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _areaController = TextEditingController();
  final _bioController = TextEditingController();
  final _latController = TextEditingController();
  final _lngController = TextEditingController();

  String? _idDocumentPath;
  String? _proofOfAddressPath;
  String? _selfiePath;

  int _step = 0;
  String? _selectedCategoryId;
  final Set<String> _selectedCategoryIds = <String>{};
  final Set<String> _selectedSubcategoryIds = <String>{};
  final Map<String, String> _subcategoryCategoryMap = <String, String>{};
  final Set<String> _selectedDays = <String>{};
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  bool _prefilled = false;

  static const _days = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(
      () async {
        await ref.read(providerControllerProvider.notifier).loadProfile();
        await ref.read(providerControllerProvider.notifier).loadCategories();
      },
    );
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _phoneController.dispose();
    _areaController.dispose();
    _bioController.dispose();
    _latController.dispose();
    _lngController.dispose();
    super.dispose();
  }

  bool _validateStep() {
    if (_step == 0) {
      return _displayNameController.text.trim().isNotEmpty &&
          _phoneController.text.trim().isNotEmpty &&
          _areaController.text.trim().isNotEmpty &&
          _bioController.text.trim().isNotEmpty;
    }
    if (_step == 1) {
      return _selectedSubcategoryIds.isNotEmpty;
    }
    if (_step == 2) {
      return _selectedDays.isNotEmpty && _startTime != null && _endTime != null;
    }
    if (_step == 3) {
      return _idDocumentPath != null &&
          _proofOfAddressPath != null;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(providerControllerProvider);
    final controller = ref.read(providerControllerProvider.notifier);
    final profile = state.profile;

    if (!_prefilled && profile != null) {
      _prefilled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _prefillFromProfile(profile, controller);
      });
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Provider Onboarding')),
      body: state.isLoading && state.categories.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                LinearProgressIndicator(value: (_step + 1) / 4),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (_step == 0) _aboutStep(),
                      if (_step == 1) _skillsStep(state, controller),
                      if (_step == 2) _availabilityStep(),
                      if (_step == 3) _documentsStep(),
                      if (state.errorMessage != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          state.errorMessage!,
                          style: TextStyle(color: Theme.of(context).colorScheme.error),
                        ),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      if (_step > 0)
                        Expanded(
                          child: OutlinedButton(
                            onPressed: state.isSubmitting
                                ? null
                                : () => setState(() => _step -= 1),
                            child: const Text('Back'),
                          ),
                        ),
                      if (_step > 0) const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: state.isSubmitting
                              ? null
                              : () async {
                                  if (!_validateStep()) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Complete required fields first.'),
                                      ),
                                    );
                                    return;
                                  }
                                  if (_step < 3) {
                                    setState(() => _step += 1);
                                    return;
                                  }
                                  final startTimeText = _startTime?.format(context);
                                  final endTimeText = _endTime?.format(context);
                                  if (_idDocumentPath == null ||
                                      _proofOfAddressPath == null) {
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'ID document and proof of address are required.',
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  final verificationPayload = jsonEncode({
                                    'submittedAt': DateTime.now()
                                        .toUtc()
                                        .toIso8601String(),
                                    'documents': {
                                      'idDocumentPath': _idDocumentPath,
                                      'proofOfAddressPath': _proofOfAddressPath,
                                      'selfiePath': _selfiePath,
                                    },
                                    'availability': {
                                      'days': _selectedDays.toList(),
                                      'startTime': startTimeText,
                                      'endTime': endTimeText,
                                    },
                                    'note':
                                        'Complete verification to receive job offers.',
                                  });
                                  final ok = await controller.completeOnboarding(
                                    displayName: _displayNameController.text.trim(),
                                    phone: _phoneController.text.trim(),
                                    area: _areaController.text.trim(),
                                    bio: _bioController.text.trim(),
                                    selectedCategoryIds: _selectedCategoryIds.toList(),
                                    selectedSubcategoryIds: _selectedSubcategoryIds.toList(),
                                    lat: double.tryParse(_latController.text.trim()),
                                    lng: double.tryParse(_lngController.text.trim()),
                                    profileImageKey: _selfiePath,
                                    verificationNotes: verificationPayload,
                                    idDocumentPath: _idDocumentPath,
                                    proofOfAddressPath: _proofOfAddressPath,
                                    verificationStatus: 'PENDING',
                                  );
                                  if (!context.mounted) return;
                                  if (!ok) {
                                    final errorMessage = ref
                                            .read(providerControllerProvider)
                                            .errorMessage ??
                                        'Unable to submit onboarding.';
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(errorMessage)),
                                    );
                                    return;
                                  }
                                  ref.read(authControllerProvider.notifier).markOnboardingCompleted();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Onboarding submitted successfully.'),
                                    ),
                                  );
                                  if (!context.mounted) return;
                                  context.go('/provider/verification');
                                },
                          child: state.isSubmitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Text(_step == 3 ? 'Submit' : 'Continue'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _aboutStep() {
    return Column(
      children: [
        TextField(
          controller: _displayNameController,
          decoration: const InputDecoration(labelText: 'Full Name / Business Name'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: 'Phone'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _areaController,
          decoration: const InputDecoration(labelText: 'City / Service Area'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _bioController,
          minLines: 3,
          maxLines: 4,
          decoration: const InputDecoration(labelText: 'Bio'),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _latController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Latitude (optional)'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _lngController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Longitude (optional)'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: _fillCurrentLocation,
            icon: const Icon(Icons.my_location),
            label: const Text('Use current location'),
          ),
        ),
      ],
    );
  }

  Widget _skillsStep(ProviderState state, ProviderController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _selectedCategoryId,
          decoration: const InputDecoration(labelText: 'Category'),
          items: state.categories
              .map(
                (category) => DropdownMenuItem<String>(
                  value: category.id,
                  child: Text(category.name),
                ),
              )
              .toList(),
          onChanged: (value) async {
            if (value == null) return;
            setState(() {
              _selectedCategoryId = value;
              _selectedCategoryIds.add(value);
            });
            await controller.loadSubcategories(value);
          },
        ),
        const SizedBox(height: 12),
        ...state.subcategories.map(
          (subcategory) => CheckboxListTile(
            value: _selectedSubcategoryIds.contains(subcategory.id),
            onChanged: (selected) {
              setState(() {
                if (selected == true) {
                  _selectedSubcategoryIds.add(subcategory.id);
                  _subcategoryCategoryMap[subcategory.id] = subcategory.categoryId;
                  _selectedCategoryIds.add(subcategory.categoryId);
                } else {
                  _selectedSubcategoryIds.remove(subcategory.id);
                  final removedCategoryId = _subcategoryCategoryMap.remove(subcategory.id);
                  if (removedCategoryId != null &&
                      !_subcategoryCategoryMap.values.contains(removedCategoryId)) {
                    _selectedCategoryIds.remove(removedCategoryId);
                  }
                }
              });
            },
            title: Text(subcategory.name),
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ],
    );
  }

  Widget _availabilityStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Availability Days'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: _days.map((day) {
            final selected = _selectedDays.contains(day);
            return FilterChip(
              selected: selected,
              onSelected: (value) {
                setState(() {
                  if (value) {
                    _selectedDays.add(day);
                  } else {
                    _selectedDays.remove(day);
                  }
                });
              },
              label: Text(day),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: _startTime ?? const TimeOfDay(hour: 8, minute: 0),
                  );
                  if (picked == null) return;
                  setState(() => _startTime = picked);
                },
                child: Text(_startTime == null ? 'Start time' : _startTime!.format(context)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: _endTime ?? const TimeOfDay(hour: 17, minute: 0),
                  );
                  if (picked == null) return;
                  setState(() => _endTime = picked);
                },
                child: Text(_endTime == null ? 'End time' : _endTime!.format(context)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _documentsStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Complete verification to receive job offers.',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        const Text(
          'Required: ID document and proof of address. '
          'Selfie is optional for now (liveness check will be added later).',
        ),
        const SizedBox(height: 16),
        _documentTile(
          label: 'Government ID (required)',
          selectedPath: _idDocumentPath,
          onPick: () => _pickDocument((path) => _idDocumentPath = path),
        ),
        _documentTile(
          label: 'Proof of Address (required)',
          selectedPath: _proofOfAddressPath,
          onPick: () => _pickDocument((path) => _proofOfAddressPath = path),
        ),
        _documentTile(
          label: 'Selfie (will be used as your profile photo)',
          selectedPath: _selfiePath,
          onPick: _pickSelfie,
          isOptional: true,
        ),
      ],
    );
  }

  Widget _documentTile({
    required String label,
    required String? selectedPath,
    required Future<void> Function() onPick,
    bool isOptional = false,
  }) {
    final hasFile = selectedPath != null && selectedPath.isNotEmpty;
    final subtitleText = hasFile
        ? selectedPath
        : (isOptional ? 'Optional' : 'Not uploaded');
    return Card(
      child: ListTile(
        title: Text(label),
        subtitle: Text(subtitleText),
        trailing: OutlinedButton(
          onPressed: onPick,
          child: Text(hasFile ? 'Change' : 'Upload'),
        ),
      ),
    );
  }

  void _prefillFromProfile(
    ProviderProfile profile,
    ProviderController controller,
  ) {
    setState(() {
      _displayNameController.text = profile.displayName;
      _phoneController.text = profile.phone;
      _areaController.text = profile.serviceAreaText;
      _bioController.text = profile.bio;
      _latController.text = profile.lat?.toStringAsFixed(6) ?? '';
      _lngController.text = profile.lng?.toStringAsFixed(6) ?? '';
      _idDocumentPath = profile.idDocumentPath;
      _proofOfAddressPath = profile.proofOfAddressPath;
      _selfiePath = profile.profileImageKey;
      _selectedCategoryIds
        ..clear()
        ..addAll(profile.categoryIds);
      _selectedSubcategoryIds
        ..clear()
        ..addAll(profile.subcategoryIds);
      _selectedCategoryId =
          profile.categoryIds.isNotEmpty ? profile.categoryIds.first : null;
      if (profile.idDocumentPath != null && profile.proofOfAddressPath != null) {
        _step = 3;
      } else if (profile.subcategoryIds.isNotEmpty) {
        _step = 1;
      } else {
        _step = 0;
      }
    });

    final categoryId = _selectedCategoryId;
    if (categoryId != null) {
      controller.loadSubcategories(categoryId);
    }
  }

  Future<void> _fillCurrentLocation() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Location services are disabled.')),
        );
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Location permission not granted.')),
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        _latController.text = position.latitude.toStringAsFixed(6);
        _lngController.text = position.longitude.toStringAsFixed(6);
      });
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Unable to fetch your location.')),
      );
    }
  }

  Future<void> _pickDocument(void Function(String? path) setter) async {
    final result = await FilePicker.platform.pickFiles(allowMultiple: false);
    if (result == null || result.files.isEmpty) return;
    final path = result.files.single.path;
    if (path == null || path.isEmpty) return;
    setState(() => setter(path));
  }

  Future<void> _pickSelfie() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1280,
      imageQuality: 82,
    );
    if (image == null) return;
    setState(() => _selfiePath = image.path);
  }

}
