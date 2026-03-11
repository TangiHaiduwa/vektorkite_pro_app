enum SupportTicketType {
  generalSupport,
  reportProvider,
  disputeBooking,
}

String supportTicketTypeToGraphql(SupportTicketType type) {
  switch (type) {
    case SupportTicketType.generalSupport:
      return 'GENERAL_SUPPORT';
    case SupportTicketType.reportProvider:
      return 'REPORT_PROVIDER';
    case SupportTicketType.disputeBooking:
      return 'DISPUTE_BOOKING';
  }
}

abstract class SupportRepository {
  Future<void> createTicket({
    required SupportTicketType type,
    required String subject,
    required String message,
    String? bookingId,
  });
}
