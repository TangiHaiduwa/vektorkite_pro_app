import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vektorkit_pro/core/routing/route_paths.dart';
import 'package:vektorkit_pro/core/widgets/enter_transition.dart';
import 'package:vektorkit_pro/features/auth/application/auth_controller.dart';
import 'package:vektorkit_pro/features/auth/application/auth_state.dart';
import 'package:vektorkit_pro/features/jobs/application/jobs_controller.dart';
import 'package:vektorkit_pro/features/provider/application/provider_controller.dart';

class ProviderHomeScreen extends ConsumerStatefulWidget {
  const ProviderHomeScreen({super.key});

  @override
  ConsumerState<ProviderHomeScreen> createState() => _ProviderHomeScreenState();
}

class _ProviderHomeScreenState extends ConsumerState<ProviderHomeScreen> {
  ProviderSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _authSubscription = ref.listenManual<AuthState>(
      authControllerProvider,
      (previous, next) {
        if (next.status == AuthStatus.authenticated) {
          _loadData();
        }
      },
    );
    final authState = ref.read(authControllerProvider);
    if (authState.status == AuthStatus.authenticated) {
      _loadData();
    }
  }

  @override
  void dispose() {
    _authSubscription?.close();
    super.dispose();
  }

  Future<void> _loadData() async {
    await ref.read(providerControllerProvider.notifier).loadProfile();
    await ref.read(jobsControllerProvider.notifier).refreshJobs();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final providerState = ref.watch(providerControllerProvider);
    final jobsState = ref.watch(jobsControllerProvider);
    final profile = providerState.profile;
    final verificationStatus = profile?.verificationStatus ?? 'PENDING';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            onPressed: () => ref.read(authControllerProvider.notifier).signOut(),
            icon: const Icon(Icons.logout),
            tooltip: 'Sign Out',
          ),
        ],
      ),
      body: providerState.isLoading && profile == null
          ? const Center(child: CircularProgressIndicator())
          : EnterTransition(
              child: RefreshIndicator(
                onRefresh: () async {
                  if (authState.status != AuthStatus.authenticated) return;
                  await _loadData();
                },
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                  children: [
                    _header(
                      context,
                      displayName: profile?.displayName ?? 'Provider',
                      verification: profile?.verificationStatus ?? 'PENDING',
                      canAcceptJobs: profile?.canAcceptJobs ?? false,
                    ),
                    if (profile == null || !profile.canAcceptJobs) ...[
                      const SizedBox(height: 12),
                      _bannerCard(
                        context,
                        title: verificationStatus == 'PENDING'
                            ? 'Documents submitted'
                            : 'Complete your profile',
                        subtitle: verificationStatus == 'PENDING'
                            ? 'Awaiting approval. You will receive job offers after verification.'
                            : 'Verify your documents and finish your profile to receive job offers.',
                        ctaLabel: verificationStatus == 'PENDING'
                            ? 'View status'
                            : 'Finish onboarding',
                        onTap: () => context.push(
                          verificationStatus == 'PENDING'
                              ? RoutePaths.verificationPending
                              : RoutePaths.onboarding,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    _sectionHeader('Today'),
                    const SizedBox(height: 10),
                    _statsStrip(
                      pending: jobsState.pendingCount,
                      active: jobsState.activeCount,
                      completed: jobsState.completedCount,
                    ),
                    const SizedBox(height: 16),
                    _sectionHeader('Quick actions'),
                    const SizedBox(height: 10),
                    _actionGrid(context),
                    const SizedBox(height: 12),
                    _panel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Need help?',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Reach support or manage your account settings.',
                            style: TextStyle(color: Color(0xFF6B7280)),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => context.push(RoutePaths.support),
                                  icon: const Icon(Icons.support_agent_outlined),
                                  label: const Text('Support'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => context.push(RoutePaths.providerSettings),
                                  icon: const Icon(Icons.settings_outlined),
                                  label: const Text('Settings'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _header(
    BuildContext context, {
    required String displayName,
    required String verification,
    required bool canAcceptJobs,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: Colors.white,
        border: Border.all(color: const Color(0x1A6D28D9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFF4EBFF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  canAcceptJobs ? Icons.verified : Icons.hourglass_bottom,
                  color: const Color(0xFF6D28D9),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  displayName,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: canAcceptJobs
                      ? const Color(0xFFE0F7EC)
                      : const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  canAcceptJobs ? 'Verified' : 'Pending',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Verification: $verification',
            style: const TextStyle(color: Color(0xFF6B7280)),
          ),
        ],
      ),
    );
  }

  Widget _panel({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFCFDFE),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x11000000)),
      ),
      child: child,
    );
  }

  Widget _bannerCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String ctaLabel,
    required VoidCallback onTap,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF5B21B6),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.lock_open, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(color: Color(0xFFE9D5FF), height: 1.3),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: onTap,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(ctaLabel),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_forward, size: 16),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const Spacer(),
      ],
    );
  }

  Widget _statsStrip({
    required int pending,
    required int active,
    required int completed,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x11000000)),
      ),
      child: Row(
        children: [
          _statItem('Pending', pending, Icons.notifications_active_outlined),
          _divider(),
          _statItem('Active', active, Icons.work_history_outlined),
          _divider(),
          _statItem('Done', completed, Icons.check_circle_outline),
        ],
      ),
    );
  }

  Widget _statItem(String label, int value, IconData icon) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 18, color: const Color(0xFF6D28D9)),
          const SizedBox(height: 6),
          Text(
            value.toString(),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF6B7280))),
        ],
      ),
    );
  }

  Widget _divider() {
    return Container(
      width: 1,
      height: 40,
      color: const Color(0x11000000),
    );
  }

  Widget _actionGrid(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _actionCard(
                context,
                title: 'Jobs',
                subtitle: 'Requests & active',
                icon: Icons.work_outline,
                onTap: () => context.push(RoutePaths.jobs),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _actionCard(
                context,
                title: 'Earnings',
                subtitle: 'Payout summary',
                icon: Icons.payments_outlined,
                onTap: () => context.push(RoutePaths.earnings),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _actionCard(
                context,
                title: 'Profile',
                subtitle: 'Update details',
                icon: Icons.person_outline,
                onTap: () => context.push(RoutePaths.providerProfile),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _actionCard(
                context,
                title: 'Store',
                subtitle: 'Sell products',
                icon: Icons.storefront_outlined,
                onTap: () => context.push(RoutePaths.sellProducts),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _actionCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Ink(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0x11000000)),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFF4EBFF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: const Color(0xFF6D28D9)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
