import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vektorkit_pro/core/utils/app_logger.dart';
import 'package:vektorkit_pro/features/support/data/appsync_support_repository.dart';
import 'package:vektorkit_pro/features/support/domain/support_repository.dart';

final supportRepositoryProvider = Provider<SupportRepository>(
  (ref) => const AppSyncSupportRepository(),
);

class SupportScreen extends ConsumerStatefulWidget {
  const SupportScreen({super.key});

  @override
  ConsumerState<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends ConsumerState<SupportScreen> {
  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();
  final _bookingIdController = TextEditingController();

  SupportTicketType _type = SupportTicketType.generalSupport;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _subjectController.dispose();
    _messageController.dispose();
    _bookingIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Support')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<SupportTicketType>(
            initialValue: _type,
            decoration: const InputDecoration(labelText: 'Ticket type'),
            items: const [
              DropdownMenuItem(
                value: SupportTicketType.generalSupport,
                child: Text('General support'),
              ),
              DropdownMenuItem(
                value: SupportTicketType.reportProvider,
                child: Text('Report provider issue'),
              ),
              DropdownMenuItem(
                value: SupportTicketType.disputeBooking,
                child: Text('Dispute booking'),
              ),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() => _type = value);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _subjectController,
            decoration: const InputDecoration(labelText: 'Subject'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _messageController,
            minLines: 4,
            maxLines: 6,
            decoration: const InputDecoration(labelText: 'Message'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _bookingIdController,
            decoration: const InputDecoration(
              labelText: 'Booking ID (optional)',
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _isSubmitting ? null : _submit,
            child: _isSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Submit ticket'),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    final subject = _subjectController.text.trim();
    final message = _messageController.text.trim();
    if (subject.isEmpty || message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Subject and message are required.')),
      );
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      await ref.read(supportRepositoryProvider).createTicket(
        type: _type,
        subject: subject,
        message: message,
        bookingId: _bookingIdController.text.trim().isEmpty
            ? null
            : _bookingIdController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Support ticket submitted.')));
      _subjectController.clear();
      _messageController.clear();
      _bookingIdController.clear();
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to submit support ticket',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to submit support ticket.')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }
}
