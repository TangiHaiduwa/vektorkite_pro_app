import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vektorkit_pro/core/widgets/enter_transition.dart';
import 'package:vektorkit_pro/features/provider/application/provider_controller.dart';
import 'package:vektorkit_pro/features/provider/domain/provider_profile.dart';

class ProviderProfileScreen extends ConsumerStatefulWidget {
  const ProviderProfileScreen({super.key});

  @override
  ConsumerState<ProviderProfileScreen> createState() =>
      _ProviderProfileScreenState();
}

class _ProviderProfileScreenState extends ConsumerState<ProviderProfileScreen> {
  final _displayNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _areaController = TextEditingController();
  final _bioController = TextEditingController();
  final _latController = TextEditingController();
  final _lngController = TextEditingController();
  final _profileImageKeyController = TextEditingController();

  bool _saving = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(
      () => ref.read(providerControllerProvider.notifier).loadProfile(),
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
    _profileImageKeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(providerControllerProvider);
    final profile = state.profile;

    if (!_initialized && profile != null) {
      _initialized = true;
      _displayNameController.text = profile.displayName;
      _phoneController.text = profile.phone;
      _areaController.text = profile.serviceAreaText;
      _bioController.text = profile.bio;
      _latController.text = profile.lat?.toString() ?? '';
      _lngController.text = profile.lng?.toString() ?? '';
      _profileImageKeyController.text = profile.profileImageKey ?? '';
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: state.isLoading && profile == null
          ? const Center(child: CircularProgressIndicator())
          : EnterTransition(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _headerCard(context, profile),
                  const SizedBox(height: 14),
                  _sectionCard(
                    title: 'Contact',
                    child: Column(
                      children: [
                        TextField(
                          controller: _displayNameController,
                          decoration: const InputDecoration(labelText: 'Display name'),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _phoneController,
                          decoration: const InputDecoration(labelText: 'Phone'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _sectionCard(
                    title: 'Service area',
                    child: TextField(
                      controller: _areaController,
                      decoration: const InputDecoration(labelText: 'City / Area'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _sectionCard(
                    title: 'Bio',
                    child: TextField(
                      controller: _bioController,
                      minLines: 3,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        labelText: 'Tell customers about your experience',
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _sectionCard(
                    title: 'Profile photo',
                    child: TextField(
                      controller: _profileImageKeyController,
                      decoration: const InputDecoration(
                        labelText: 'Avatar key (S3 key, optional)',
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _sectionCard(
                    title: 'Location coordinates',
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _latController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(labelText: 'Latitude'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _lngController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(labelText: 'Longitude'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _saving ? null : () => _save(profile),
                    child: _saving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save profile'),
                  ),
                ],
              ),
            ),
    );
  }

  Future<void> _save(ProviderProfile? profile) async {
    final existingSubcategoryIds = profile?.subcategoryIds;
    if (existingSubcategoryIds == null) return;
    final displayName = _displayNameController.text.trim();
    final phone = _phoneController.text.trim();
    final area = _areaController.text.trim();
    final bio = _bioController.text.trim();
    if (displayName.isEmpty || phone.isEmpty || area.isEmpty || bio.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Display name, phone, area and bio are required.')),
      );
      return;
    }
    setState(() => _saving = true);
    final ok = await ref.read(providerControllerProvider.notifier).updateProfile(
      displayName: displayName,
      phone: phone,
      area: area,
      bio: bio,
      selectedCategoryIds: profile?.categoryIds ?? const <String>[],
      selectedSubcategoryIds: existingSubcategoryIds,
      lat: double.tryParse(_latController.text.trim()),
      lng: double.tryParse(_lngController.text.trim()),
      profileImageKey: _profileImageKeyController.text.trim().isEmpty
          ? null
          : _profileImageKeyController.text.trim(),
      idDocumentPath: profile?.idDocumentPath,
      proofOfAddressPath: profile?.proofOfAddressPath,
      verificationStatus: profile?.verificationStatus,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'Profile updated.' : 'Unable to update profile.')),
    );
  }

  Widget _headerCard(BuildContext context, ProviderProfile? profile) {
    final verification = profile?.verificationStatus ?? 'PENDING';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x11000000)),
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: const Color(0xFFF4EBFF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.person, color: Color(0xFF6D28D9)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile?.displayName ?? 'Provider',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Verification: $verification',
                  style: const TextStyle(color: Color(0xFF6B7280)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x11000000)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}
