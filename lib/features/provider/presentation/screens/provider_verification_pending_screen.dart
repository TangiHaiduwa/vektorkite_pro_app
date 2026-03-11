import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vektorkit_pro/core/routing/route_paths.dart';
import 'package:vektorkit_pro/features/provider/application/provider_controller.dart';

class ProviderVerificationPendingScreen extends ConsumerWidget {
  const ProviderVerificationPendingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(providerControllerProvider);
    final profile = state.profile;

    return Scaffold(
      appBar: AppBar(title: const Text('Verification Status')),
      body: profile == null
          ? const Center(child: Text('No submission found.'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _statusCard(profile.displayName, profile.verificationStatus),
                const SizedBox(height: 12),
                _detailsCard(profile),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => context.push(RoutePaths.onboarding),
                  child: const Text('Edit submission'),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: state.isSubmitting
                      ? null
                      : () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (dialogContext) => AlertDialog(
                              title: const Text('Withdraw submission?'),
                              content: const Text(
                                'This will delete your current verification submission '
                                'and reset onboarding.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.of(dialogContext).pop(false),
                                  child: const Text('Cancel'),
                                ),
                                FilledButton(
                                  onPressed: () =>
                                      Navigator.of(dialogContext).pop(true),
                                  child: const Text('Withdraw'),
                                ),
                              ],
                            ),
                          );
                          if (confirmed != true) return;
                          final ok = await ref
                              .read(providerControllerProvider.notifier)
                              .withdrawOnboarding();
                          if (!context.mounted) return;
                          if (!ok) {
                            final message = ref
                                    .read(providerControllerProvider)
                                    .errorMessage ??
                                'Unable to reset onboarding.';
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(message)),
                            );
                            return;
                          }
                          context.go(RoutePaths.onboarding);
                        },
                  child: state.isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Withdraw and start over'),
                ),
              ],
            ),
    );
  }

  Widget _statusCard(String name, String status) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFFEDE9FE), Color(0xFFF5F3FF)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.verified_user_outlined, color: Color(0xFF6D28D9)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'Documents submitted. Status: $status',
                  style: const TextStyle(color: Color(0xFF6B7280)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailsCard(dynamic profile) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Submitted documents',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          _docRow('ID document', profile.idDocumentPath),
          _docRow('Proof of address', profile.proofOfAddressPath),
          _docRow('Selfie', profile.profileImageKey),
        ],
      ),
    );
  }

  Widget _docRow(String title, String? path) {
    final hasFile = path != null && path.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            hasFile ? Icons.check_circle : Icons.hourglass_bottom,
            size: 18,
            color: hasFile ? const Color(0xFF16A34A) : const Color(0xFF9CA3AF),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$title${hasFile ? '' : ' (missing)'}',
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
