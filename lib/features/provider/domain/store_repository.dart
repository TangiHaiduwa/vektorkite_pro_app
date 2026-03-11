import 'package:vektorkit_pro/features/provider/domain/store_models.dart';

abstract class ProviderStoreRepository {
  Future<ProviderStore?> getMyStore();
  Future<ProviderStore?> getStoreById(String id);
  Future<ProviderStore> upsertStore(StoreUpsertInput input);
  Future<List<ProviderProduct>> listProductsByStore(String storeId);
  Future<ProviderProduct> upsertProduct(ProviderProductInput input);
  Future<void> deleteProduct(String productId);
  Future<List<ProviderCatalogCategory>> listCategories();
  Future<List<ProviderCatalogSubcategory>> listSubcategories(String categoryId);
}
