import 'dart:convert';

import 'package:amplify_flutter/amplify_flutter.dart';
import 'package:vektorkit_pro/features/provider/domain/store_models.dart';
import 'package:vektorkit_pro/features/provider/domain/store_repository.dart';

class AppSyncStoreRepository implements ProviderStoreRepository {
  const AppSyncStoreRepository();

  static const _storesByOwnerQuery = r'''
query StoresByOwnerSub($ownerSub: ID!) {
  storesByOwnerSub(ownerSub: $ownerSub, limit: 1) {
    items {
      id
      ownerSub
      name
      phone
      city
      address
      status
    }
  }
}
''';

  static const _getStoreQuery = r'''
query GetStore($id: ID!) {
  getStore(id: $id) {
    id
    ownerSub
    name
    phone
    city
    address
    status
  }
}
''';

  static const _createStoreMutation = r'''
mutation CreateStore($input: CreateStoreInput!) {
  createStore(input: $input) {
    id
    ownerSub
    name
    phone
    city
    address
    status
  }
}
''';

  static const _updateStoreMutation = r'''
mutation UpdateStore($input: UpdateStoreInput!) {
  updateStore(input: $input) {
    id
    ownerSub
    name
    phone
    city
    address
    status
  }
}
''';

  static const _productsByStoreQuery = r'''
query ProductsByStore($storeId: ID!) {
  productsByStore(storeId: $storeId, limit: 500) {
    items {
      id
      storeId
      categoryId
      subcategoryId
      title
      description
      priceNAD
      images
      stockQty
      isActive
      isSponsored
    }
  }
}
''';

  static const _createProductMutation = r'''
mutation CreateProduct($input: CreateProductInput!) {
  createProduct(input: $input) {
    id
    storeId
    categoryId
    subcategoryId
    title
    description
    priceNAD
    images
    stockQty
    isActive
    isSponsored
  }
}
''';

  static const _updateProductMutation = r'''
mutation UpdateProduct($input: UpdateProductInput!) {
  updateProduct(input: $input) {
    id
    storeId
    categoryId
    subcategoryId
    title
    description
    priceNAD
    images
    stockQty
    isActive
    isSponsored
  }
}
''';

  static const _deleteProductMutation = r'''
mutation DeleteProduct($input: DeleteProductInput!) {
  deleteProduct(input: $input) { id }
}
''';

  static const _listCategoriesQuery = r'''
query ListServiceCategories {
  listServiceCategories(limit: 300) { items { id name isActive } }
}
''';

  static const _listSubcategoriesByCategoryQuery = r'''
query ServiceSubcategoriesByCategory($categoryId: ID!) {
  serviceSubcategoriesByCategory(categoryId: $categoryId, limit: 500) {
    items { id categoryId name isActive }
  }
}
''';

  @override
  Future<ProviderStore?> getMyStore() async {
    final user = await Amplify.Auth.getCurrentUser();
    final response = await Amplify.API
        .query(
          request: GraphQLRequest<String>(
            document: _storesByOwnerQuery,
            variables: {'ownerSub': user.userId},
          ),
        )
        .response;
    if (response.errors.isNotEmpty) {
      throw Exception(response.errors.first.message);
    }
    final parsed = jsonDecode(response.data ?? '{}') as Map<String, dynamic>;
    final root = (parsed['storesByOwnerSub'] ?? {}) as Map<String, dynamic>;
    final items = (root['items'] ?? const <dynamic>[]) as List<dynamic>;
    final first = items.whereType<Map<String, dynamic>>().toList();
    if (first.isEmpty) return null;
    return _mapStore(first.first);
  }

  @override
  Future<ProviderStore?> getStoreById(String id) async {
    final response = await Amplify.API
        .query(
          request: GraphQLRequest<String>(
            document: _getStoreQuery,
            variables: {'id': id},
          ),
        )
        .response;
    if (response.errors.isNotEmpty) {
      throw Exception(response.errors.first.message);
    }
    final parsed = jsonDecode(response.data ?? '{}') as Map<String, dynamic>;
    final raw = parsed['getStore'];
    if (raw is! Map<String, dynamic>) return null;
    return _mapStore(raw);
  }

  @override
  Future<ProviderStore> upsertStore(StoreUpsertInput input) async {
    final user = await Amplify.Auth.getCurrentUser();
    final existing = await getMyStore();
    final phoneValue = _normalize(input.phone);
    final payload = <String, dynamic>{
      'id': input.id ?? existing?.id,
      'ownerSub': user.userId,
      'name': input.name,
      'phone': phoneValue,
      'city': input.city,
      'address': input.address,
      if (existing == null) 'status': 'APPROVED',
    }..removeWhere((_, value) => value == null);
    final response = await Amplify.API
        .mutate(
          request: GraphQLRequest<String>(
            document: existing == null ? _createStoreMutation : _updateStoreMutation,
            variables: {'input': payload},
          ),
        )
        .response;
    if (response.errors.isNotEmpty) {
      throw Exception(response.errors.first.message);
    }
    final parsed = jsonDecode(response.data ?? '{}') as Map<String, dynamic>;
    final key = existing == null ? 'createStore' : 'updateStore';
    return _mapStore((parsed[key] ?? {}) as Map<String, dynamic>);
  }

  @override
  Future<List<ProviderProduct>> listProductsByStore(String storeId) async {
    final response = await Amplify.API
        .query(
          request: GraphQLRequest<String>(
            document: _productsByStoreQuery,
            variables: {'storeId': storeId},
          ),
        )
        .response;
    if (response.errors.isNotEmpty) {
      throw Exception(response.errors.first.message);
    }
    final parsed = jsonDecode(response.data ?? '{}') as Map<String, dynamic>;
    final root = (parsed['productsByStore'] ?? {}) as Map<String, dynamic>;
    final items = (root['items'] ?? const <dynamic>[]) as List<dynamic>;
    return items.whereType<Map<String, dynamic>>().map(_mapProduct).toList();
  }

  @override
  Future<ProviderProduct> upsertProduct(ProviderProductInput input) async {
    final user = await Amplify.Auth.getCurrentUser();
    final payload = <String, dynamic>{
      if (input.id != null) 'id': input.id,
      if (input.id == null) 'ownerSub': user.userId,
      'storeId': input.storeId,
      'categoryId': input.categoryId,
      'subcategoryId': input.subcategoryId,
      'title': input.title,
      'description': input.description,
      'priceNAD': input.priceNad,
      'images': input.images,
      'stockQty': input.stockQty,
      'isActive': input.isActive,
      'isSponsored': input.isSponsored,
    };
    final response = await Amplify.API
        .mutate(
          request: GraphQLRequest<String>(
            document: input.id == null ? _createProductMutation : _updateProductMutation,
            variables: {'input': payload},
          ),
        )
        .response;
    if (response.errors.isNotEmpty) {
      throw Exception(response.errors.first.message);
    }
    final parsed = jsonDecode(response.data ?? '{}') as Map<String, dynamic>;
    final key = input.id == null ? 'createProduct' : 'updateProduct';
    return _mapProduct((parsed[key] ?? {}) as Map<String, dynamic>);
  }

  @override
  Future<void> deleteProduct(String productId) async {
    final response = await Amplify.API
        .mutate(
          request: GraphQLRequest<String>(
            document: _deleteProductMutation,
            variables: {
              'input': {'id': productId},
            },
          ),
        )
        .response;
    if (response.errors.isNotEmpty) {
      throw Exception(response.errors.first.message);
    }
  }

  @override
  Future<List<ProviderCatalogCategory>> listCategories() async {
    final response = await Amplify.API
        .query(request: GraphQLRequest<String>(document: _listCategoriesQuery))
        .response;
    if (response.errors.isNotEmpty) {
      throw Exception(response.errors.first.message);
    }
    final parsed = jsonDecode(response.data ?? '{}') as Map<String, dynamic>;
    final root = (parsed['listServiceCategories'] ?? {}) as Map<String, dynamic>;
    final items = (root['items'] ?? const <dynamic>[]) as List<dynamic>;
    return items
        .whereType<Map<String, dynamic>>()
        .where((raw) => (raw['isActive'] as bool?) ?? true)
        .map(
          (raw) => ProviderCatalogCategory(
            id: (raw['id'] as String?) ?? '',
            name: (raw['name'] as String?) ?? '',
          ),
        )
        .where((item) => item.id.isNotEmpty && item.name.isNotEmpty)
        .toList();
  }

  @override
  Future<List<ProviderCatalogSubcategory>> listSubcategories(
    String categoryId,
  ) async {
    final response = await Amplify.API
        .query(
          request: GraphQLRequest<String>(
            document: _listSubcategoriesByCategoryQuery,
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
    final items = (root['items'] ?? const <dynamic>[]) as List<dynamic>;
    return items
        .whereType<Map<String, dynamic>>()
        .where((raw) => (raw['isActive'] as bool?) ?? true)
        .map(
          (raw) => ProviderCatalogSubcategory(
            id: (raw['id'] as String?) ?? '',
            categoryId: (raw['categoryId'] as String?) ?? categoryId,
            name: (raw['name'] as String?) ?? '',
          ),
        )
        .where((item) => item.id.isNotEmpty && item.name.isNotEmpty)
        .toList();
  }

  ProviderStore _mapStore(Map<String, dynamic> raw) {
    return ProviderStore(
      id: (raw['id'] as String?) ?? '',
      ownerSub: (raw['ownerSub'] as String?) ?? '',
      name: (raw['name'] as String?) ?? '',
      phone: raw['phone'] as String?,
      city: (raw['city'] as String?) ?? '',
      address: (raw['address'] as String?) ?? '',
      status: providerStoreStatusFromApi(raw['status'] as String?),
    );
  }

  ProviderProduct _mapProduct(Map<String, dynamic> raw) {
    return ProviderProduct(
      id: (raw['id'] as String?) ?? '',
      storeId: (raw['storeId'] as String?) ?? '',
      categoryId: (raw['categoryId'] as String?) ?? '',
      subcategoryId: raw['subcategoryId'] as String?,
      title: (raw['title'] as String?) ?? '',
      description: raw['description'] as String?,
      priceNad: ((raw['priceNAD'] as num?) ?? 0).toDouble(),
      images: (raw['images'] as List<dynamic>? ?? const <dynamic>[])
          .map((value) => value.toString())
          .toList(),
      stockQty: ((raw['stockQty'] as num?) ?? 0).toInt(),
      isActive: (raw['isActive'] as bool?) ?? true,
      isSponsored: (raw['isSponsored'] as bool?) ?? false,
    );
  }

  String? _normalize(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
