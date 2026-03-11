import 'dart:convert';
import 'dart:math';

import 'package:amplify_flutter/amplify_flutter.dart';
import 'package:vektorkit_pro/features/jobs/domain/provider_booking.dart';
import 'package:vektorkit_pro/features/jobs/domain/provider_jobs_repository.dart';
import 'package:vektorkit_pro/features/provider/domain/provider_profile.dart';

class AppSyncProviderJobsRepository implements ProviderJobsRepository {
  const AppSyncProviderJobsRepository();
  static const double _defaultMaxDistanceKm = 30;

  static const _bookingsBySubcategoryQuery = r'''
query BookingsBySubcategory($subcategoryId: ID!, $limit: Int) {
  bookingsBySubcategory(subcategoryId: $subcategoryId, limit: $limit) {
    items {
      id
      customerId
      categoryId
      subcategoryId
      providerId
      status
      description
      addressText
      isScheduled
      scheduledFor
      requestedAt
      estimatedMin
      estimatedMax
      finalPrice
      currency
      customerNote
      lat
      lng
    }
  }
}
''';

  static const _bookingsByProviderQuery = r'''
query BookingsByProvider($providerId: ID!, $limit: Int) {
  bookingsByProvider(providerId: $providerId, limit: $limit) {
    items {
      id
      customerId
      categoryId
      subcategoryId
      providerId
      status
      description
      addressText
      isScheduled
      scheduledFor
      requestedAt
      estimatedMin
      estimatedMax
      finalPrice
      currency
      customerNote
      lat
      lng
    }
  }
}
''';

  static const _listBookingsFallbackQuery = r'''
query ListBookings($limit: Int) {
  listBookings(limit: $limit) {
    items {
      id
      customerId
      categoryId
      subcategoryId
      providerId
      status
      description
      addressText
      isScheduled
      scheduledFor
      requestedAt
      estimatedMin
      estimatedMax
      finalPrice
      currency
      customerNote
      lat
      lng
    }
  }
}
''';

  static const _getBookingQuery = r'''
query GetBooking($id: ID!) {
  getBooking(id: $id) {
    id
    customerId
    categoryId
    subcategoryId
    providerId
    status
    description
    addressText
    isScheduled
    scheduledFor
    requestedAt
    estimatedMin
    estimatedMax
    finalPrice
    currency
    customerNote
    lat
    lng
  }
}
''';

  static const _updateBookingMutation = r'''
mutation UpdateBooking($input: UpdateBookingInput!) {
  updateBooking(input: $input) {
    id
  }
}
''';

  @override
  Future<List<ProviderBooking>> fetchRelevantRequests({
    required ProviderProfile profile,
  }) async {
    final bookingById = <String, ProviderBooking>{};
    final subcategoryIds = profile.subcategoryIds.toSet().toList();

    try {
      for (final subcategoryId in subcategoryIds) {
        final items = await _queryBookingsBySubcategory(subcategoryId);
        for (final item in items) {
          bookingById[item.id] = item;
        }
      }
    } catch (_) {
      final fallback = await _listAllBookings();
      for (final item in fallback) {
        if (item.subcategoryId != null && subcategoryIds.contains(item.subcategoryId)) {
          bookingById[item.id] = item;
        }
      }
    }

    final normalizedArea = profile.serviceAreaText.trim().toLowerCase();
    final withDistance = bookingById.values.map((booking) {
      final distance = _distanceKm(
        providerLat: profile.lat,
        providerLng: profile.lng,
        bookingLat: booking.lat,
        bookingLng: booking.lng,
      );
      return booking.copyWith(distanceKm: distance);
    });

    final filtered = withDistance.where((booking) {
      if (booking.status == ProviderBookingStatus.pendingMatch) {
        if (booking.distanceKm != null) {
          return booking.distanceKm! <= _defaultMaxDistanceKm;
        }
        if (normalizedArea.isEmpty) return true;
        return booking.addressText.toLowerCase().contains(normalizedArea);
      }
      if (booking.status == ProviderBookingStatus.requested) {
        if (booking.providerId == null || booking.providerId!.isEmpty) {
          if (booking.distanceKm != null) {
            return booking.distanceKm! <= _defaultMaxDistanceKm;
          }
          if (normalizedArea.isEmpty) return true;
          return booking.addressText.toLowerCase().contains(normalizedArea);
        }
        return booking.providerId == profile.id;
      }
      return false;
    }).toList()
      ..sort((a, b) {
        if (a.distanceKm != null && b.distanceKm != null) {
          final byDistance = a.distanceKm!.compareTo(b.distanceKm!);
          if (byDistance != 0) return byDistance;
        }
        if (a.distanceKm != null && b.distanceKm == null) return -1;
        if (a.distanceKm == null && b.distanceKm != null) return 1;
        final aTime = a.requestedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = b.requestedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });
    return filtered;
  }

  @override
  Future<List<ProviderBooking>> fetchProviderBookings({
    required String providerId,
  }) async {
    try {
      return _queryBookingsByProvider(providerId);
    } catch (_) {
      final all = await _listAllBookings();
      return all.where((b) => b.providerId == providerId).toList();
    }
  }

  @override
  Future<ProviderBooking?> getBookingById(String bookingId) async {
    final response = await Amplify.API
        .query(
          request: GraphQLRequest<String>(
            document: _getBookingQuery,
            variables: {'id': bookingId},
          ),
        )
        .response;
    if (response.errors.isNotEmpty) {
      throw Exception(response.errors.first.message);
    }
    final data = jsonDecode(response.data ?? '{}') as Map<String, dynamic>;
    final raw = data['getBooking'];
    if (raw is! Map<String, dynamic>) return null;
    return _mapBooking(raw);
  }

  @override
  Future<void> acceptBooking({
    required String bookingId,
    required String providerId,
  }) async {
    await _updateBooking(
      input: {
        'id': bookingId,
        'providerId': providerId,
        'status': providerBookingStatusToGraphql(ProviderBookingStatus.assigned),
      },
    );
  }

  @override
  Future<void> declineBooking(String bookingId) async {
    await _updateBooking(
      input: {
        'id': bookingId,
        'providerId': null,
        'status': providerBookingStatusToGraphql(ProviderBookingStatus.pendingMatch),
      },
    );
  }

  @override
  Future<void> startBooking(String bookingId) async {
    await _updateBooking(
      input: {
        'id': bookingId,
        'status': providerBookingStatusToGraphql(ProviderBookingStatus.inProgress),
      },
    );
  }

  @override
  Future<void> completeBooking(String bookingId) async {
    await _updateBooking(
      input: {
        'id': bookingId,
        'status': providerBookingStatusToGraphql(ProviderBookingStatus.completed),
      },
    );
  }

  Future<List<ProviderBooking>> _queryBookingsBySubcategory(String subcategoryId) async {
    final response = await Amplify.API
        .query(
          request: GraphQLRequest<String>(
            document: _bookingsBySubcategoryQuery,
            variables: {'subcategoryId': subcategoryId, 'limit': 500},
          ),
        )
        .response;
    if (response.errors.isNotEmpty) {
      throw Exception(response.errors.first.message);
    }
    final parsed = jsonDecode(response.data ?? '{}') as Map<String, dynamic>;
    final root = (parsed['bookingsBySubcategory'] ?? {}) as Map<String, dynamic>;
    final items = (root['items'] ?? const <dynamic>[]) as List<dynamic>;
    return items.whereType<Map<String, dynamic>>().map(_mapBooking).toList();
  }

  Future<List<ProviderBooking>> _queryBookingsByProvider(String providerId) async {
    final response = await Amplify.API
        .query(
          request: GraphQLRequest<String>(
            document: _bookingsByProviderQuery,
            variables: {'providerId': providerId, 'limit': 500},
          ),
        )
        .response;
    if (response.errors.isNotEmpty) {
      throw Exception(response.errors.first.message);
    }
    final parsed = jsonDecode(response.data ?? '{}') as Map<String, dynamic>;
    final root = (parsed['bookingsByProvider'] ?? {}) as Map<String, dynamic>;
    final items = (root['items'] ?? const <dynamic>[]) as List<dynamic>;
    return items.whereType<Map<String, dynamic>>().map(_mapBooking).toList();
  }

  Future<List<ProviderBooking>> _listAllBookings() async {
    final response = await Amplify.API
        .query(
          request: GraphQLRequest<String>(
            document: _listBookingsFallbackQuery,
            variables: {'limit': 1000},
          ),
        )
        .response;
    if (response.errors.isNotEmpty) {
      throw Exception(response.errors.first.message);
    }
    final parsed = jsonDecode(response.data ?? '{}') as Map<String, dynamic>;
    final root = (parsed['listBookings'] ?? {}) as Map<String, dynamic>;
    final items = (root['items'] ?? const <dynamic>[]) as List<dynamic>;
    return items.whereType<Map<String, dynamic>>().map(_mapBooking).toList();
  }

  Future<void> _updateBooking({
    required Map<String, dynamic> input,
  }) async {
    final response = await Amplify.API
        .mutate(
          request: GraphQLRequest<String>(
            document: _updateBookingMutation,
            variables: {'input': input},
          ),
        )
        .response;
    if (response.errors.isNotEmpty) {
      throw Exception(response.errors.first.message);
    }
  }

  ProviderBooking _mapBooking(Map<String, dynamic> raw) {
    return ProviderBooking(
      id: (raw['id'] as String?) ?? '',
      customerId: (raw['customerId'] as String?) ?? '',
      categoryId: (raw['categoryId'] as String?) ?? '',
      subcategoryId: raw['subcategoryId'] as String?,
      providerId: raw['providerId'] as String?,
      status: providerBookingStatusFromString(raw['status'] as String?),
      description: (raw['description'] as String?) ?? '',
      addressText: (raw['addressText'] as String?) ?? '',
      isScheduled: (raw['isScheduled'] as bool?) ?? false,
      scheduledFor: _parseDateTime(raw['scheduledFor']),
      requestedAt: _parseDateTime(raw['requestedAt']),
      estimatedMin: (raw['estimatedMin'] as num?)?.toDouble(),
      estimatedMax: (raw['estimatedMax'] as num?)?.toDouble(),
      finalPrice: (raw['finalPrice'] as num?)?.toDouble(),
      currency: (raw['currency'] as String?) ?? 'NAD',
      customerNote: raw['customerNote'] as String?,
      distanceKm: null,
      lat: (raw['lat'] as num?)?.toDouble(),
      lng: (raw['lng'] as num?)?.toDouble(),
    );
  }

  DateTime? _parseDateTime(Object? value) {
    final raw = value as String?;
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw)?.toLocal();
  }

  double? _distanceKm({
    required double? providerLat,
    required double? providerLng,
    required double? bookingLat,
    required double? bookingLng,
  }) {
    if (providerLat == null ||
        providerLng == null ||
        bookingLat == null ||
        bookingLng == null) {
      return null;
    }

    final dLat = _degreesToRadians(bookingLat - providerLat);
    final dLng = _degreesToRadians(bookingLng - providerLng);
    final a =
        (sin(dLat / 2) * sin(dLat / 2)) +
        cos(_degreesToRadians(providerLat)) *
            cos(_degreesToRadians(bookingLat)) *
            (sin(dLng / 2) * sin(dLng / 2));
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return 6371 * c;
  }

  double _degreesToRadians(double degrees) => degrees * pi / 180;
}
