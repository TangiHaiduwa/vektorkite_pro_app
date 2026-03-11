import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:amplify_flutter/amplify_flutter.dart';
import 'package:vektorkit_pro/core/utils/app_logger.dart';
import 'package:vektorkit_pro/features/jobs/application/jobs_state.dart';
import 'package:vektorkit_pro/features/jobs/data/appsync_provider_jobs_repository.dart';
import 'package:vektorkit_pro/features/jobs/domain/provider_booking.dart';
import 'package:vektorkit_pro/features/jobs/domain/provider_jobs_repository.dart';
import 'package:vektorkit_pro/features/provider/application/provider_controller.dart';
import 'package:vektorkit_pro/features/provider/domain/provider_repository.dart';

final providerJobsRepositoryProvider = Provider<ProviderJobsRepository>(
  (ref) => const AppSyncProviderJobsRepository(),
);

final jobsControllerProvider = StateNotifierProvider<JobsController, JobsState>(
  (ref) => JobsController(
    jobsRepository: ref.read(providerJobsRepositoryProvider),
    providerRepository: ref.read(providerDataRepositoryProvider),
  ),
);

class JobsController extends StateNotifier<JobsState> {
  JobsController({
    required ProviderJobsRepository jobsRepository,
    required ProviderRepository providerRepository,
  }) : _jobsRepository = jobsRepository,
       _providerRepository = providerRepository,
       super(const JobsState());

  final ProviderJobsRepository _jobsRepository;
  final ProviderRepository _providerRepository;

  Future<void> refreshJobs() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final profile = await _providerRepository.getCurrentProvider();
      if (profile == null) {
        state = state.copyWith(
          isLoading: false,
          requests: const [],
          active: const [],
          history: const [],
        );
        return;
      }

      final results = await Future.wait<List<ProviderBooking>>([
        profile.canAcceptJobs
            ? _jobsRepository.fetchRelevantRequests(profile: profile)
            : Future<List<ProviderBooking>>.value(const <ProviderBooking>[]),
        _jobsRepository.fetchProviderBookings(providerId: profile.id),
      ]);

      final requests = results[0];
      final mine = results[1];
      final active = mine.where((booking) {
        return booking.status == ProviderBookingStatus.assigned ||
            booking.status == ProviderBookingStatus.inProgress;
      }).toList()
        ..sort((a, b) {
          final aTime = a.requestedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bTime = b.requestedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return bTime.compareTo(aTime);
        });

      final history = mine.where((booking) {
        return booking.status == ProviderBookingStatus.completed ||
            booking.status == ProviderBookingStatus.cancelled;
      }).toList()
        ..sort((a, b) {
          final aTime = a.requestedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bTime = b.requestedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return bTime.compareTo(aTime);
        });

      state = state.copyWith(
        isLoading: false,
        requests: requests,
        active: active,
        history: history,
      );
    } on AuthException catch (error, stackTrace) {
      AppLogger.error(
        'Failed to load jobs (auth)',
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(
        isLoading: false,
        requests: const [],
        active: const [],
        history: const [],
        errorMessage: 'Please sign in to view jobs.',
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to load jobs',
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to load jobs.',
      );
    }
  }

  Future<ProviderBooking?> getBookingById(String bookingId) async {
    final local = [
      ...state.requests,
      ...state.active,
      ...state.history,
    ].where((booking) => booking.id == bookingId);
    if (local.isNotEmpty) return local.first;

    try {
      return await _jobsRepository.getBookingById(bookingId);
    } on AuthException catch (error, stackTrace) {
      AppLogger.error(
        'Failed to load booking (auth)',
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(errorMessage: 'Please sign in to view bookings.');
      return null;
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to load booking',
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(errorMessage: 'Unable to load booking.');
      return null;
    }
  }

  Future<bool> acceptBooking({
    required String bookingId,
    required String providerId,
  }) async {
    state = state.copyWith(isActionLoading: true, clearError: true);
    try {
      final profile = await _providerRepository.getCurrentProvider();
      if (profile == null || !profile.canAcceptJobs) {
        state = state.copyWith(
          isActionLoading: false,
          errorMessage: 'Only verified providers can accept jobs.',
        );
        return false;
      }
      await _jobsRepository.acceptBooking(
        bookingId: bookingId,
        providerId: providerId,
      );
      await refreshJobs();
      state = state.copyWith(isActionLoading: false);
      return true;
    } on AuthException catch (error, stackTrace) {
      AppLogger.error(
        'Failed to accept booking (auth)',
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(
        isActionLoading: false,
        errorMessage: 'Session expired. Please sign in again.',
      );
      return false;
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to accept booking',
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(
        isActionLoading: false,
        errorMessage: 'Unable to accept booking.',
      );
      return false;
    }
  }

  Future<bool> declineBooking(String bookingId) async {
    state = state.copyWith(isActionLoading: true, clearError: true);
    try {
      await _jobsRepository.declineBooking(bookingId);
      await refreshJobs();
      state = state.copyWith(isActionLoading: false);
      return true;
    } on AuthException catch (error, stackTrace) {
      AppLogger.error(
        'Failed to decline booking (auth)',
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(
        isActionLoading: false,
        errorMessage: 'Session expired. Please sign in again.',
      );
      return false;
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to decline booking',
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(
        isActionLoading: false,
        errorMessage: 'Unable to decline booking.',
      );
      return false;
    }
  }

  Future<bool> startBooking(String bookingId) async {
    state = state.copyWith(isActionLoading: true, clearError: true);
    try {
      await _jobsRepository.startBooking(bookingId);
      await refreshJobs();
      state = state.copyWith(isActionLoading: false);
      return true;
    } on AuthException catch (error, stackTrace) {
      AppLogger.error(
        'Failed to start booking (auth)',
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(
        isActionLoading: false,
        errorMessage: 'Session expired. Please sign in again.',
      );
      return false;
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to start booking',
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(
        isActionLoading: false,
        errorMessage: 'Unable to start booking.',
      );
      return false;
    }
  }

  Future<bool> completeBooking(String bookingId) async {
    state = state.copyWith(isActionLoading: true, clearError: true);
    try {
      await _jobsRepository.completeBooking(bookingId);
      await refreshJobs();
      state = state.copyWith(isActionLoading: false);
      return true;
    } on AuthException catch (error, stackTrace) {
      AppLogger.error(
        'Failed to complete booking (auth)',
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(
        isActionLoading: false,
        errorMessage: 'Session expired. Please sign in again.',
      );
      return false;
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to complete booking',
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(
        isActionLoading: false,
        errorMessage: 'Unable to complete booking.',
      );
      return false;
    }
  }
}
