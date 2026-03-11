enum ProviderBookingStatus {
  pendingMatch,
  requested,
  assigned,
  inProgress,
  completed,
  cancelled,
  unknown,
}

ProviderBookingStatus providerBookingStatusFromString(String? raw) {
  switch (raw) {
    case 'PENDING_MATCH':
      return ProviderBookingStatus.pendingMatch;
    case 'REQUESTED':
      return ProviderBookingStatus.requested;
    case 'ASSIGNED':
      return ProviderBookingStatus.assigned;
    case 'IN_PROGRESS':
      return ProviderBookingStatus.inProgress;
    case 'COMPLETED':
      return ProviderBookingStatus.completed;
    case 'CANCELLED':
      return ProviderBookingStatus.cancelled;
    default:
      return ProviderBookingStatus.unknown;
  }
}

String providerBookingStatusToGraphql(ProviderBookingStatus status) {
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
      return 'PENDING_MATCH';
  }
}

class ProviderBooking {
  const ProviderBooking({
    required this.id,
    required this.customerId,
    required this.categoryId,
    required this.subcategoryId,
    required this.providerId,
    required this.status,
    required this.description,
    required this.addressText,
    required this.isScheduled,
    required this.scheduledFor,
    required this.requestedAt,
    required this.estimatedMin,
    required this.estimatedMax,
    required this.finalPrice,
    required this.currency,
    required this.customerNote,
    required this.lat,
    required this.lng,
    this.distanceKm,
  });

  final String id;
  final String customerId;
  final String categoryId;
  final String? subcategoryId;
  final String? providerId;
  final ProviderBookingStatus status;
  final String description;
  final String addressText;
  final bool isScheduled;
  final DateTime? scheduledFor;
  final DateTime? requestedAt;
  final double? estimatedMin;
  final double? estimatedMax;
  final double? finalPrice;
  final String currency;
  final String? customerNote;
  final double? lat;
  final double? lng;
  final double? distanceKm;

  ProviderBooking copyWith({
    String? providerId,
    ProviderBookingStatus? status,
    double? lat,
    double? lng,
    double? distanceKm,
  }) {
    return ProviderBooking(
      id: id,
      customerId: customerId,
      categoryId: categoryId,
      subcategoryId: subcategoryId,
      providerId: providerId ?? this.providerId,
      status: status ?? this.status,
      description: description,
      addressText: addressText,
      isScheduled: isScheduled,
      scheduledFor: scheduledFor,
      requestedAt: requestedAt,
      estimatedMin: estimatedMin,
      estimatedMax: estimatedMax,
      finalPrice: finalPrice,
      currency: currency,
      customerNote: customerNote,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      distanceKm: distanceKm ?? this.distanceKm,
    );
  }
}
