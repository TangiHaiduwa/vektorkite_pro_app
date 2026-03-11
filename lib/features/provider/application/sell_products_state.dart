import 'package:vektorkit_pro/features/provider/domain/store_models.dart';

class SellProductsState {
  const SellProductsState({
    this.isLoading = false,
    this.isSaving = false,
    this.errorMessage,
    this.store,
    this.products = const [],
    this.categories = const [],
    this.subcategories = const [],
  });

  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;
  final ProviderStore? store;
  final List<ProviderProduct> products;
  final List<ProviderCatalogCategory> categories;
  final List<ProviderCatalogSubcategory> subcategories;

  SellProductsState copyWith({
    bool? isLoading,
    bool? isSaving,
    String? errorMessage,
    ProviderStore? store,
    List<ProviderProduct>? products,
    List<ProviderCatalogCategory>? categories,
    List<ProviderCatalogSubcategory>? subcategories,
    bool clearError = false,
  }) {
    return SellProductsState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      store: store ?? this.store,
      products: products ?? this.products,
      categories: categories ?? this.categories,
      subcategories: subcategories ?? this.subcategories,
    );
  }
}
