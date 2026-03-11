import 'package:vektorkit_pro/features/jobs/domain/provider_booking.dart';
import 'package:vektorkit_pro/features/provider/domain/provider_profile.dart';

abstract class ProviderJobsRepository {
  Future<List<ProviderBooking>> fetchRelevantRequests({
    required ProviderProfile profile,
  });

  Future<List<ProviderBooking>> fetchProviderBookings({
    required String providerId,
  });

  Future<ProviderBooking?> getBookingById(String bookingId);

  Future<void> acceptBooking({
    required String bookingId,
    required String providerId,
  });

  Future<void> declineBooking(String bookingId);

  Future<void> startBooking(String bookingId);

  Future<void> completeBooking(String bookingId);
}
