import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:vektorkit_pro/core/widgets/enter_transition.dart';
import 'package:vektorkit_pro/features/auth/application/auth_controller.dart';
import 'package:vektorkit_pro/features/auth/application/auth_state.dart';
import 'package:vektorkit_pro/features/jobs/application/jobs_controller.dart';
import 'package:vektorkit_pro/features/jobs/domain/provider_booking.dart';
import 'package:vektorkit_pro/features/provider/application/provider_controller.dart';

class BookingDetailScreen extends ConsumerStatefulWidget {
  const BookingDetailScreen({required this.bookingId, super.key});

  final String bookingId;

  @override
  ConsumerState<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends ConsumerState<BookingDetailScreen> {
  ProviderBooking? _booking;
  bool _loading = true;
  bool _authListenerReady = false;

  @override
  void initState() {
    super.initState();
    if (!_authListenerReady) {
      _authListenerReady = true;
      ref.listen<AuthState>(authControllerProvider, (previous, next) {
        if (next.status == AuthStatus.authenticated) {
          _load();
        }
      });
    }
    final authState = ref.read(authControllerProvider);
    if (authState.status == AuthStatus.authenticated) {
      Future<void>.microtask(_load);
    } else {
      _loading = false;
    }
  }

  Future<void> _load() async {
    final booking = await ref
        .read(jobsControllerProvider.notifier)
        .getBookingById(widget.bookingId);
    if (!mounted) return;
    setState(() {
      _booking = booking;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final jobsState = ref.watch(jobsControllerProvider);
    final authState = ref.watch(authControllerProvider);
    final booking = _booking;
    return Scaffold(
      appBar: AppBar(title: const Text('Booking Details')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : authState.status != AuthStatus.authenticated
              ? const Center(child: Text('Please sign in to view bookings.'))
              : booking == null
                  ? const Center(child: Text('Booking not found.'))
              : EnterTransition(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _heroCard(context, booking),
                      const SizedBox(height: 12),
                      _sectionCard(
                        title: 'Location',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _infoRow(
                              icon: Icons.place_outlined,
                              label: booking.addressText,
                            ),
                            if (booking.distanceKm != null)
                              _infoRow(
                                icon: Icons.near_me_outlined,
                                label:
                                    '${booking.distanceKm!.toStringAsFixed(1)} km away',
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _sectionCard(
                        title: 'Schedule',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _infoRow(
                              icon: Icons.calendar_today_outlined,
                              label: booking.isScheduled
                                  ? _formatDateTime(booking.scheduledFor)
                                  : 'ASAP',
                            ),
                            _infoRow(
                              icon: Icons.access_time,
                              label: 'Requested ${_formatDateTime(booking.requestedAt)}',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (booking.estimatedMin != null ||
                          booking.estimatedMax != null)
                        _sectionCard(
                          title: 'Estimate',
                          child: _infoRow(
                            icon: Icons.attach_money,
                            label:
                                '${booking.estimatedMin?.toStringAsFixed(0) ?? '-'}'
                                ' - ${booking.estimatedMax?.toStringAsFixed(0) ?? '-'} ${booking.currency}',
                          ),
                        ),
                      if (booking.estimatedMin != null ||
                          booking.estimatedMax != null)
                        const SizedBox(height: 12),
                      if (booking.customerNote != null &&
                          booking.customerNote!.trim().isNotEmpty)
                        _sectionCard(
                          title: 'Customer note',
                          child: Text(
                            booking.customerNote!,
                            style: const TextStyle(color: Color(0xFF6B7280)),
                          ),
                        ),
                      const SizedBox(height: 16),
                      if (jobsState.errorMessage != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            jobsState.errorMessage!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ..._buildActions(context, booking, jobsState.isActionLoading),
                    ],
                  ),
                ),
    );
  }

  Widget _heroCard(BuildContext context, ProviderBooking booking) {
    final status = _statusLabel(booking.status);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x11000000)),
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
          const SizedBox(height: 12),
          Text(
            booking.description.isEmpty ? 'No description' : booking.description,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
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

  Widget _infoRow({required IconData icon, required String label}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xFF6B7280)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFF6B7280)),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildActions(
    BuildContext context,
    ProviderBooking booking,
    bool isActionLoading,
  ) {
    final providerProfile = ref.read(providerControllerProvider).profile;
    final providerId = providerProfile?.id;
    final canAccept = providerProfile?.canAcceptJobs ?? false;
    final actionWidgets = <Widget>[];

    if ((booking.status == ProviderBookingStatus.pendingMatch ||
            booking.status == ProviderBookingStatus.requested) &&
        providerId != null) {
      if (!canAccept) {
        actionWidgets.add(
          const Card(
            child: ListTile(
              leading: Icon(Icons.lock_outline),
              title: Text('Verification required'),
              subtitle: Text(
                'Your provider verification is still pending. You cannot accept jobs yet.',
              ),
            ),
          ),
        );
      }
      actionWidgets.add(
        ElevatedButton(
          onPressed: (!canAccept || isActionLoading)
              ? null
              : () async {
                  final navigator = Navigator.of(context);
                  final ok = await ref
                      .read(jobsControllerProvider.notifier)
                      .acceptBooking(bookingId: booking.id, providerId: providerId);
                  if (!mounted || !ok) return;
                  navigator.pop();
                },
          child: const Text('Accept booking'),
        ),
      );
      actionWidgets.add(
        const SizedBox(height: 8),
      );
      actionWidgets.add(
        OutlinedButton(
          onPressed: isActionLoading
              ? null
              : () async {
                  final navigator = Navigator.of(context);
                  final ok = await ref
                      .read(jobsControllerProvider.notifier)
                      .declineBooking(booking.id);
                  if (!mounted || !ok) return;
                  navigator.pop();
                },
          child: const Text('Decline'),
        ),
      );
    } else if (booking.status == ProviderBookingStatus.assigned) {
      actionWidgets.add(
        ElevatedButton(
          onPressed: isActionLoading
              ? null
              : () async {
                  final navigator = Navigator.of(context);
                  final ok = await ref
                      .read(jobsControllerProvider.notifier)
                      .startBooking(booking.id);
                  if (!mounted || !ok) return;
                  navigator.pop();
                },
          child: const Text('Start job'),
        ),
      );
    } else if (booking.status == ProviderBookingStatus.inProgress) {
      actionWidgets.add(
        ElevatedButton(
          onPressed: isActionLoading
              ? null
              : () async {
                  final navigator = Navigator.of(context);
                  final ok = await ref
                      .read(jobsControllerProvider.notifier)
                      .completeBooking(booking.id);
                  if (!mounted || !ok) return;
                  navigator.pop();
                },
          child: const Text('Complete job'),
        ),
      );
    }

    return actionWidgets;
  }

  String _statusLabel(ProviderBookingStatus status) {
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

  String _formatDateTime(DateTime? value) {
    if (value == null) return '-';
    return DateFormat('dd MMM yyyy, HH:mm').format(value);
  }
}
