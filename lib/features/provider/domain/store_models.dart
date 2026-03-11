enum ProviderStoreStatus { pending, approved, rejected }

ProviderStoreStatus providerStoreStatusFromApi(String? raw) {
  switch (raw?.toUpperCase()) {
    case 'APPROVED':
      return ProviderStoreStatus.approved;
    case 'REJECTED':
      return ProviderStoreStatus.rejected;
    case 'PENDING':
    default:
      return ProviderStoreStatus.pending;
  }
}

class ProviderStore {
  const ProviderStore({
    required this.id,
    required this.ownerSub,
    required this.name,
    required this.phone,
    required this.city,
    required this.address,
    required this.status,
  });

  final String id;
  final String ownerSub;
  final String? phone;
  final String name;
  final String city;
  final String address;
  final ProviderStoreStatus status;
}

class ProviderProduct {
  const ProviderProduct({
    required this.id,
    required this.storeId,
    required this.categoryId,
    required this.subcategoryId,
    required this.title,
    required this.description,
    required this.priceNad,
    required this.images,
    required this.stockQty,
    required this.isActive,
    required this.isSponsored,
  });

  final String id;
  final String storeId;
  final String categoryId;
  final String? subcategoryId;
  final String title;
  final String? description;
  final double priceNad;
  final List<String> images;
  final int stockQty;
  final bool isActive;
  final bool isSponsored;
}

class ProviderProductInput {
  const ProviderProductInput({
    this.id,
    required this.storeId,
    required this.categoryId,
    required this.subcategoryId,
    required this.title,
    required this.description,
    required this.priceNad,
    required this.images,
    required this.stockQty,
    required this.isActive,
    required this.isSponsored,
  });

  final String? id;
  final String storeId;
  final String categoryId;
  final String? subcategoryId;
  final String title;
  final String? description;
  final double priceNad;
  final List<String> images;
  final int stockQty;
  final bool isActive;
  final bool isSponsored;
}

class StoreUpsertInput {
  const StoreUpsertInput({
    this.id,
    required this.name,
    required this.phone,
    required this.city,
    required this.address,
  });

  final String? id;
  final String name;
  final String? phone;
  final String city;
  final String address;
}

class ProviderCatalogCategory {
  const ProviderCatalogCategory({
    required this.id,
    required this.name,
  });

  final String id;
  final String name;
}

class ProviderCatalogSubcategory {
  const ProviderCatalogSubcategory({
    required this.id,
    required this.categoryId,
    required this.name,
  });

  final String id;
  final String categoryId;
  final String name;
}
