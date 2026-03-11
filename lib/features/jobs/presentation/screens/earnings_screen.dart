import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:vektorkit_pro/core/widgets/enter_transition.dart';
import 'package:vektorkit_pro/features/jobs/application/jobs_controller.dart';

class EarningsScreen extends ConsumerStatefulWidget {
  const EarningsScreen({super.key});

  @override
  ConsumerState<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends ConsumerState<EarningsScreen> {
  final _currency = NumberFormat.currency(symbol: 'NAD ');

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(
      () => ref.read(jobsControllerProvider.notifier).refreshJobs(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final jobsState = ref.watch(jobsControllerProvider);
    final completed = jobsState.history.where((booking) {
      return booking.finalPrice != null;
    }).toList();
    final total = completed.fold<double>(
      0,
      (sum, booking) => sum + (booking.finalPrice ?? 0),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Earnings')),
      body: EnterTransition(
        child: RefreshIndicator(
          onRefresh: () => ref.read(jobsControllerProvider.notifier).refreshJobs(),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _summaryCard(total, completed.length),
              const SizedBox(height: 14),
              _sectionHeader('Payout stats'),
              const SizedBox(height: 10),
              _statsRow(
                total: total,
                count: completed.length,
              ),
              const SizedBox(height: 16),
              _sectionHeader('Recent payouts'),
              const SizedBox(height: 10),
              if (completed.isEmpty)
                _emptyState()
              else
                ...completed.map(
                  (booking) => _earningTile(
                    title:
                        booking.description.isEmpty ? 'Job' : booking.description,
                    subtitle: booking.addressText,
                    amount: _currency.format(booking.finalPrice ?? 0),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryCard(double total, int count) {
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
          const Text(
            'Total earnings',
            style: TextStyle(color: Color(0xFF6B7280)),
          ),
          const SizedBox(height: 6),
          Text(
            _currency.format(total),
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          Text(
            '$count completed jobs',
            style: const TextStyle(color: Color(0xFF6B7280)),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    );
  }

  Widget _statsRow({required double total, required int count}) {
    return Row(
      children: [
        Expanded(
          child: _statCard(
            label: 'Average',
            value: _currency.format(count == 0 ? 0 : total / count),
            icon: Icons.show_chart,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            label: 'Paid jobs',
            value: count.toString(),
            icon: Icons.receipt_long_outlined,
          ),
        ),
      ],
    );
  }

  Widget _statCard({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x11000000)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF6D28D9)),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
        ],
      ),
    );
  }

  Widget _earningTile({
    required String title,
    required String subtitle,
    required String amount,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x11000000)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFF4EBFF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.payments_outlined, color: Color(0xFF6D28D9)),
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
          Text(amount, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x11000000)),
      ),
      child: Column(
        children: const [
          Icon(Icons.payments_outlined, size: 44, color: Color(0xFF6B7280)),
          SizedBox(height: 10),
          Text(
            'No earnings yet',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          SizedBox(height: 6),
          Text(
            'Complete verified jobs to start seeing earnings here.',
            style: TextStyle(color: Color(0xFF6B7280)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
