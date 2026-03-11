import 'package:vektorkit_pro/features/jobs/domain/provider_booking.dart';

class JobsState {
  const JobsState({
    this.isLoading = false,
    this.isActionLoading = false,
    this.errorMessage,
    this.requests = const [],
    this.active = const [],
    this.history = const [],
  });

  final bool isLoading;
  final bool isActionLoading;
  final String? errorMessage;
  final List<ProviderBooking> requests;
  final List<ProviderBooking> active;
  final List<ProviderBooking> history;

  int get pendingCount => requests.length;
  int get activeCount => active.length;
  int get completedCount => history
      .where((b) => b.status == ProviderBookingStatus.completed)
      .length;

  JobsState copyWith({
    bool? isLoading,
    bool? isActionLoading,
    String? errorMessage,
    List<ProviderBooking>? requests,
    List<ProviderBooking>? active,
    List<ProviderBooking>? history,
    bool clearError = false,
  }) {
    return JobsState(
      isLoading: isLoading ?? this.isLoading,
      isActionLoading: isActionLoading ?? this.isActionLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      requests: requests ?? this.requests,
      active: active ?? this.active,
      history: history ?? this.history,
    );
  }
}
