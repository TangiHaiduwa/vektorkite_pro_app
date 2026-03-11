import 'dart:convert';

import 'package:amplify_flutter/amplify_flutter.dart';
import 'package:vektorkit_pro/features/provider/domain/provider_profile.dart';
import 'package:vektorkit_pro/features/provider/domain/provider_repository.dart';

class AppSyncProviderRepository implements ProviderRepository {
  const AppSyncProviderRepository();

  static const _getProviderQuery = r'''
query GetProvider($id: ID!) {
  getProvider(id: $id) {
    id
    displayName
    bio
    phone
    email
    profileImageKey
    verificationNotes
    isVerified
    serviceAreaText
    verificationStatus
    idDocumentPath
    proofOfAddressPath
    categoryIds
    subcategoryIds
    lat
    lng
  }
}
''';

  static const _createProviderMutation = r'''
mutation CreateProvider($input: CreateProviderInput!) {
  createProvider(input: $input) { id }
}
''';

  static const _updateProviderMutation = r'''
mutation UpdateProvider($input: UpdateProviderInput!) {
  updateProvider(input: $input) { id }
}
''';

  static const _listCategoriesQuery = r'''
query ListServiceCategories {
  listServiceCategories(limit: 300) {
    items { id name isActive sortOrder }
  }
}
''';

  static const _subcategoriesByCategoryQuery = r'''
query ServiceSubcategoriesByCategory($categoryId: ID!) {
  serviceSubcategoriesByCategory(categoryId: $categoryId, limit: 500) {
    items { id categoryId name isActive sortOrder }
  }
}
''';

  static const _offeringsByProviderQuery = r'''
query ProviderServiceOfferingsByProvider($providerId: ID!) {
  providerServiceOfferingsByProvider(providerId: $providerId, limit: 500) {
    items { id subcategoryId }
  }
}
''';

  static const _createOfferingMutation = r'''
mutation CreateProviderServiceOffering($input: CreateProviderServiceOfferingInput!) {
  createProviderServiceOffering(input: $input) { id }
}
''';

  static const _deleteProviderMutation = r'''
mutation DeleteProvider($input: DeleteProviderInput!) {
  deleteProvider(input: $input) { id }
}
''';

  static const _deleteOfferingMutation = r'''
mutation DeleteProviderServiceOffering($input: DeleteProviderServiceOfferingInput!) {
  deleteProviderServiceOffering(input: $input) { id }
}
''';

  static const _getUserProfileQuery = r'''
query GetUserProfile($id: ID!) {
  getUserProfile(id: $id) {
    id
    role
    firstName
    lastName
    email
  }
}
''';

  static const _createUserProfileMutation = r'''
mutation CreateUserProfile($input: CreateUserProfileInput!) {
  createUserProfile(input: $input) { id role }
}
''';

  @override
  Future<ProviderProfile?> getCurrentProvider() async {
    final user = await Amplify.Auth.getCurrentUser();
    final providerData = await _fetchProviderById(user.userId);
    if (providerData == null) return null;
    final subcategoryIds = await _fetchOfferingSubcategoryIds(user.userId);
    return ProviderProfile(
      id: user.userId,
      displayName: (providerData['displayName'] as String?) ?? '',
      bio: (providerData['bio'] as String?) ?? '',
      phone: (providerData['phone'] as String?) ?? '',
      email: (providerData['email'] as String?) ?? '',
      serviceAreaText: (providerData['serviceAreaText'] as String?) ?? '',
      verificationStatus:
          (providerData['verificationStatus'] as String?) ?? 'PENDING',
      isVerified: (providerData['isVerified'] as bool?) ?? false,
      lat: (providerData['lat'] as num?)?.toDouble(),
      lng: (providerData['lng'] as num?)?.toDouble(),
      profileImageKey: providerData['profileImageKey'] as String?,
      verificationNotes: providerData['verificationNotes'] as String?,
      idDocumentPath: providerData['idDocumentPath'] as String?,
      proofOfAddressPath: providerData['proofOfAddressPath'] as String?,
      categoryIds: (providerData['categoryIds'] as List<dynamic>? ?? const [])
          .map((value) => value.toString())
          .toList(),
      subcategoryIds:
          (providerData['subcategoryIds'] as List<dynamic>? ?? subcategoryIds)
              .map((value) => value.toString())
              .toList(),
    );
  }

  @override
  Future<bool> hasCurrentProviderProfile() async {
    final provider = await getCurrentProvider();
    if (provider == null) return false;
    await _assertProviderRole();
    return true;
  }

  @override
  Future<String?> getCurrentUserRole() async {
    final user = await Amplify.Auth.getCurrentUser();
    final existing = await _fetchUserProfileById(user.userId);
    if (existing == null) return null;
    return _normalize(existing['role'] as String?);
  }

  @override
  Future<void> ensureProviderUserProfile() async {
    final user = await Amplify.Auth.getCurrentUser();
    final existing = await _fetchUserProfileById(user.userId);
    if (existing == null) {
      final attrs = await Amplify.Auth.fetchUserAttributes();
      final attrMap = <String, String>{
        for (final attr in attrs) attr.userAttributeKey.key: attr.value,
      };
      final firstName = _normalize(attrMap['given_name']) ?? 'Provider';
      final lastName = _normalize(attrMap['family_name']) ?? 'User';
      final email = _normalize(attrMap['email']) ?? '';
      final createResponse = await Amplify.API
          .mutate(
            request: GraphQLRequest<String>(
              document: _createUserProfileMutation,
              variables: {
                'input': {
                  'id': user.userId,
                  'firstName': firstName,
                  'lastName': lastName,
                  'email': email,
                  'role': 'PROVIDER',
                  'isActive': true,
                },
              },
            ),
          )
          .response;
      if (createResponse.errors.isNotEmpty) {
        throw Exception(createResponse.errors.first.message);
      }
      return;
    }

    final role = _normalize(existing['role'] as String?);
    if (role != 'PROVIDER') {
      throw Exception('Unauthorized role for provider app.');
    }
  }

  @override
  Future<List<ServiceCategoryOption>> fetchCategories() async {
    final response = await Amplify.API
        .query(request: GraphQLRequest<String>(document: _listCategoriesQuery))
        .response;
    if (response.errors.isNotEmpty) {
      throw Exception(response.errors.first.message);
    }
    final parsed = jsonDecode(response.data ?? '{}') as Map<String, dynamic>;
    final root = (parsed['listServiceCategories'] ?? {}) as Map<String, dynamic>;
    final items = (root['items'] ?? const []) as List<dynamic>;
    return items
        .whereType<Map<String, dynamic>>()
        .where((e) => (e['isActive'] as bool?) ?? true)
        .map(
          (e) => ServiceCategoryOption(
            id: (e['id'] as String?) ?? '',
            name: (e['name'] as String?) ?? '',
          ),
        )
        .where((e) => e.id.isNotEmpty && e.name.isNotEmpty)
        .toList();
  }

  @override
  Future<List<ServiceSubcategoryOption>> fetchSubcategories(
    String categoryId,
  ) async {
    final response = await Amplify.API
        .query(
          request: GraphQLRequest<String>(
            document: _subcategoriesByCategoryQuery,
            variables: {'categoryId': categoryId},
          ),
        )
        .response;
    if (response.errors.isNotEmpty) {
      throw Exception(response.errors.first.message);
    }
    final parsed = jsonDecode(response.data ?? '{}') as Map<String, dynamic>;
    final root =
        (parsed['serviceSubcategoriesByCategory'] ?? {}) as Map<String, dynamic>;
    final items = (root['items'] ?? const []) as List<dynamic>;
    return items
        .whereType<Map<String, dynamic>>()
        .where((e) => (e['isActive'] as bool?) ?? true)
        .map(
          (e) => ServiceSubcategoryOption(
            id: (e['id'] as String?) ?? '',
            categoryId: (e['categoryId'] as String?) ?? categoryId,
            name: (e['name'] as String?) ?? '',
          ),
        )
        .where((e) => e.id.isNotEmpty && e.name.isNotEmpty)
        .toList();
  }

  @override
  Future<void> upsertProviderProfile({
    required String displayName,
    required String phone,
    required String area,
    required String bio,
    required List<String> categoryIds,
    required List<String> subcategoryIds,
    double? lat,
    double? lng,
    String? profileImageKey,
    String? verificationNotes,
    String? idDocumentPath,
    String? proofOfAddressPath,
    String? verificationStatus,
  }) async {
    await _assertProviderRole();

    final user = await Amplify.Auth.getCurrentUser();
    final attrs = await Amplify.Auth.fetchUserAttributes();
    final attrMap = <String, String>{
      for (final attr in attrs) attr.userAttributeKey.key: attr.value,
    };
    final email = _normalize(attrMap['email']);

    final existing = await _fetchProviderById(user.userId);
    final displayNameValue = _normalize(displayName);
    if (displayNameValue == null) {
      throw Exception('Display name is required.');
    }
    final input = <String, dynamic>{
      'id': user.userId,
      'displayName': displayNameValue,
      'currency': 'NAD',
      'verificationStatus': verificationStatus ??
          (existing == null
              ? 'PENDING'
              : (existing['verificationStatus'] as String? ?? 'PENDING')),
      'isVerified': existing == null
          ? false
          : (existing['isVerified'] as bool? ?? false),
      'lat': lat,
      'lng': lng,
    };
    _putIfNotBlank(input, 'phone', phone);
    _putIfNotBlank(input, 'email', email);
    _putIfNotBlank(input, 'bio', bio);
    _putIfNotBlank(input, 'serviceAreaText', area);
    _putIfNotBlank(
      input,
      'idDocumentPath',
      idDocumentPath ?? (existing?['idDocumentPath'] as String?),
    );
    _putIfNotBlank(
      input,
      'proofOfAddressPath',
      proofOfAddressPath ?? (existing?['proofOfAddressPath'] as String?),
    );
    _putIfNotBlank(
      input,
      'profileImageKey',
      profileImageKey ?? (existing?['profileImageKey'] as String?),
    );
    _putIfNotBlank(
      input,
      'verificationNotes',
      verificationNotes ?? (existing?['verificationNotes'] as String?),
    );
    if (categoryIds.isNotEmpty) {
      input['categoryIds'] = categoryIds;
    }
    if (subcategoryIds.isNotEmpty) {
      input['subcategoryIds'] = subcategoryIds;
    }

    final mutation = existing == null ? _createProviderMutation : _updateProviderMutation;
    final mutationResponse = await Amplify.API
        .mutate(
          request: GraphQLRequest<String>(
            document: mutation,
            variables: {'input': input},
          ),
        )
        .response;
    if (mutationResponse.errors.isNotEmpty) {
      throw Exception(mutationResponse.errors.first.message);
    }

    final existingOfferings = await _fetchOfferingSubcategoryIds(user.userId);
    for (final subcategoryId in subcategoryIds) {
      if (existingOfferings.contains(subcategoryId)) continue;
      final response = await Amplify.API
          .mutate(
            request: GraphQLRequest<String>(
              document: _createOfferingMutation,
              variables: {
                'input': {
                  'id': '${user.userId}-$subcategoryId',
                  'providerId': user.userId,
                  'subcategoryId': subcategoryId,
                  'isActive': true,
                  'currency': 'NAD',
                },
              },
            ),
          )
          .response;
      if (response.errors.isNotEmpty) {
        throw Exception(response.errors.first.message);
      }
    }
  }

  @override
  Future<void> deleteCurrentProviderProfile() async {
    final user = await Amplify.Auth.getCurrentUser();
    final existingOfferings = await _fetchOfferingSubcategoryIds(user.userId);
    for (final subcategoryId in existingOfferings) {
      final response = await Amplify.API
          .mutate(
            request: GraphQLRequest<String>(
              document: _deleteOfferingMutation,
              variables: {
                'input': {'id': '${user.userId}-$subcategoryId'},
              },
            ),
          )
          .response;
      if (response.errors.isNotEmpty) {
        throw Exception(response.errors.first.message);
      }
    }
    final response = await Amplify.API
        .mutate(
          request: GraphQLRequest<String>(
            document: _deleteProviderMutation,
            variables: {
              'input': {'id': user.userId},
            },
          ),
        )
        .response;
    if (response.errors.isNotEmpty) {
      throw Exception(response.errors.first.message);
    }
  }

  Future<Map<String, dynamic>?> _fetchProviderById(String providerId) async {
    final response = await Amplify.API
        .query(
          request: GraphQLRequest<String>(
            document: _getProviderQuery,
            variables: {'id': providerId},
          ),
        )
        .response;
    if (response.errors.isNotEmpty) {
      throw Exception(response.errors.first.message);
    }
    final parsed = jsonDecode(response.data ?? '{}') as Map<String, dynamic>;
    final provider = parsed['getProvider'];
    if (provider == null || provider is! Map<String, dynamic>) return null;
    return provider;
  }

  Future<List<String>> _fetchOfferingSubcategoryIds(String providerId) async {
    final response = await Amplify.API
        .query(
          request: GraphQLRequest<String>(
            document: _offeringsByProviderQuery,
            variables: {'providerId': providerId},
          ),
        )
        .response;
    if (response.errors.isNotEmpty) {
      throw Exception(response.errors.first.message);
    }
    final parsed = jsonDecode(response.data ?? '{}') as Map<String, dynamic>;
    final root =
        (parsed['providerServiceOfferingsByProvider'] ?? {}) as Map<String, dynamic>;
    final items = (root['items'] ?? const []) as List<dynamic>;
    return items
        .whereType<Map<String, dynamic>>()
        .map((e) => e['subcategoryId'] as String?)
        .whereType<String>()
        .toList();
  }

  Future<void> _assertProviderRole() async {
    final role = await getCurrentUserRole();
    if (role != 'PROVIDER') {
      throw Exception('Unauthorized role for provider app.');
    }
  }

  Future<Map<String, dynamic>?> _fetchUserProfileById(String userId) async {
    final response = await Amplify.API
        .query(
          request: GraphQLRequest<String>(
            document: _getUserProfileQuery,
            variables: {'id': userId},
          ),
        )
        .response;
    if (response.errors.isNotEmpty) {
      throw Exception(response.errors.first.message);
    }
    final parsed = jsonDecode(response.data ?? '{}') as Map<String, dynamic>;
    final profile = parsed['getUserProfile'];
    if (profile is! Map<String, dynamic>) return null;
    return profile;
  }

  String? _normalize(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  void _putIfNotBlank(Map<String, dynamic> input, String key, String? value) {
    final normalized = _normalize(value);
    if (normalized != null) {
      input[key] = normalized;
    }
  }
}
