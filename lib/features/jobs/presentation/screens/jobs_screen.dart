import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:vektorkit_pro/core/routing/route_paths.dart';
import 'package:vektorkit_pro/core/widgets/enter_transition.dart';
import 'package:vektorkit_pro/features/auth/application/auth_controller.dart';
import 'package:vektorkit_pro/features/auth/application/auth_state.dart';
import 'package:vektorkit_pro/features/jobs/application/jobs_controller.dart';
import 'package:vektorkit_pro/features/jobs/domain/provider_booking.dart';

class JobsScreen extends ConsumerStatefulWidget {
  const JobsScreen({super.key});

  @override
  ConsumerState<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends ConsumerState<JobsScreen> {
  ProviderSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _authSubscription = ref.listenManual<AuthState>(
      authControllerProvider,
      (previous, next) {
        if (next.status == AuthStatus.authenticated) {
          _loadJobs();
        }
      },
    );
    final authState = ref.read(authControllerProvider);
    if (authState.status == AuthStatus.authenticated) {
      _loadJobs();
    }
  }

  @override
  void dispose() {
    _authSubscription?.close();
    super.dispose();
  }

  Future<void> _loadJobs() async {
    await ref.read(jobsControllerProvider.notifier).refreshJobs();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(jobsControllerProvider);
    final authState = ref.watch(authControllerProvider);
    return Scaffold(
      backgroundColor: const Color(0xFFF6F4FA),
      body: EnterTransition(
        child: DefaultTabController(
          length: 3,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
                child: Row(
                  children: [
                    Text(
                      'Jobs',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF1F0A3E),
                          ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () =>
                          ref.read(jobsControllerProvider.notifier).refreshJobs(),
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Refresh',
                    ),
                  ],
                ),
              ),
              const _TabHeader(),
              if (state.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    state.errorMessage!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    if (authState.status != AuthStatus.authenticated) return;
                    await _loadJobs();
                  },
                  child: TabBarView(
                    children: [
                      _BookingList(
                        bookings: state.requests,
                        isLoading: state.isLoading,
                        emptyTitle: 'No job requests right now',
                        emptySubtitle:
                            'You are currently not matching open requests in your area/skills.',
                        emptyActionLabel: 'Update service area',
                        emptyAction: () {},
                        onTap: (bookingId) => context.push(
                          RoutePaths.bookingDetailPath(bookingId),
                        ),
                      ),
                      _BookingList(
                        bookings: state.active,
                        isLoading: state.isLoading,
                        emptyTitle: 'No active jobs',
                        emptySubtitle: 'Accepted jobs will show up here.',
                        emptyActionLabel: 'View requests',
                        emptyAction: () {},
                        onTap: (bookingId) => context.push(
                          RoutePaths.bookingDetailPath(bookingId),
                        ),
                      ),
                      _BookingList(
                        bookings: state.history,
                        isLoading: state.isLoading,
                        emptyTitle: 'No completed history yet',
                        emptySubtitle: 'Completed and cancelled jobs appear here.',
                        emptyActionLabel: 'See all jobs',
                        emptyAction: () {},
                        onTap: (bookingId) => context.push(
                          RoutePaths.bookingDetailPath(bookingId),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class _TabHeader extends StatelessWidget {
  const _TabHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 6, 20, 6),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: TabBar(
        labelColor: const Color(0xFF6D28D9),
        unselectedLabelColor: const Color(0xFF6B7280),
        indicator: BoxDecoration(
          color: const Color(0xFFF4EBFF),
          borderRadius: BorderRadius.circular(14),
        ),
        tabs: const [
          Tab(child: FittedBox(child: Text('Requests'))),
          Tab(child: FittedBox(child: Text('Active'))),
          Tab(child: FittedBox(child: Text('History'))),
        ],
      ),
    );
  }
}

class _BookingList extends StatelessWidget {
  const _BookingList({
    required this.bookings,
    required this.isLoading,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.emptyActionLabel,
    required this.emptyAction,
    required this.onTap,
  });

  final List<ProviderBooking> bookings;
  final bool isLoading;
  final String emptyTitle;
  final String emptySubtitle;
  final String emptyActionLabel;
  final VoidCallback emptyAction;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    if (isLoading && bookings.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        children: const [
          _LoadingCard(),
          SizedBox(height: 12),
          _BookingSkeletonTile(),
          _BookingSkeletonTile(),
        ],
      );
    }

    if (bookings.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _emptyState(
            context,
            title: emptyTitle,
            subtitle: emptySubtitle,
            actionLabel: emptyActionLabel,
            onAction: emptyAction,
          ),
        ],
      );
    }

    return ListView.separated(
      itemCount: bookings.length,
      separatorBuilder: (_, index) => const SizedBox(height: 8),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      itemBuilder: (context, index) {
        final booking = bookings[index];
        return _bookingCard(context, booking, onTap);
      },
    );
  }

  static String _statusLabel(ProviderBookingStatus status) {
    switch (status) {
      case ProviderBookingStatus.pendingMatch:
        return 'PENDING_MATCH';
      case ProviderBookingStatus.requested:
        return 'REQUESTED';
      case ProviderBookingStatus.assigned:
        return 'ASSIGNED';
      case ProviderBookingStatus.inProgress:
        return 'IN_PROGRESS';
      case ProviderBookingStatus.completed:
        return 'COMPLETED';
      case ProviderBookingStatus.cancelled:
        return 'CANCELLED';
      case ProviderBookingStatus.unknown:
        return 'UNKNOWN';
    }
  }

  static String _formatDateTime(DateTime? value) {
    if (value == null) return '-';
    return DateFormat('dd MMM, HH:mm').format(value);
  }

  Widget _bookingCard(
    BuildContext context,
    ProviderBooking booking,
    ValueChanged<String> onTap,
  ) {
    final status = _statusLabel(booking.status);
    return InkWell(
      onTap: () => onTap(booking.id),
      borderRadius: BorderRadius.circular(18),
      child: Ink(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 18,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4EBFF),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    status,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF6D28D9),
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  _formatDateTime(booking.requestedAt),
                  style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              booking.description.isEmpty ? 'No description' : booking.description,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              booking.addressText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFF6B7280)),
            ),
            if (booking.distanceKm != null) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.place_outlined, size: 16, color: Color(0xFF6B7280)),
                  const SizedBox(width: 4),
                  Text(
                    '${booking.distanceKm!.toStringAsFixed(1)} km away',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _emptyState(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFF4EBFF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.inbox_outlined, color: Color(0xFF6D28D9)),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(color: Color(0xFF6B7280)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: onAction,
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}


class _BookingSkeletonTile extends StatelessWidget {
  const _BookingSkeletonTile();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: _SkeletonCard(),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          const CircularProgressIndicator(strokeWidth: 2),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Loading jobs...',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1F0A3E),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 84,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: const Center(
        child: Text(
          'No jobs yet',
          style: TextStyle(color: Color(0xFF94A3B8)),
        ),
      ),
    );
  }
}
