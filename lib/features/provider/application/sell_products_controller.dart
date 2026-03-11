import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vektorkit_pro/core/utils/app_logger.dart';
import 'package:vektorkit_pro/features/provider/application/sell_products_state.dart';
import 'package:vektorkit_pro/features/provider/data/appsync_store_repository.dart';
import 'package:vektorkit_pro/features/provider/domain/store_models.dart';
import 'package:vektorkit_pro/features/provider/domain/store_repository.dart';

final providerStoreRepositoryProvider = Provider<ProviderStoreRepository>(
  (ref) => const AppSyncStoreRepository(),
);

final sellProductsControllerProvider =
    StateNotifierProvider<SellProductsController, SellProductsState>(
      (ref) => SellProductsController(ref.read(providerStoreRepositoryProvider)),
    );

class SellProductsController extends StateNotifier<SellProductsState> {
  SellProductsController(this._repository) : super(const SellProductsState());

  final ProviderStoreRepository _repository;

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final categories = await _repository.listCategories();
      final store = await _repository.getMyStore();
      final products = store == null
          ? const <ProviderProduct>[]
          : await _repository.listProductsByStore(store.id);
      state = state.copyWith(
        isLoading: false,
        categories: categories,
        store: store,
        products: products,
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to load sell products dashboard',
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to load store/products.',
      );
    }
  }

  Future<void> loadSubcategories(String categoryId) async {
    try {
      final subcategories = await _repository.listSubcategories(categoryId);
      state = state.copyWith(subcategories: subcategories);
    } catch (_) {
      state = state.copyWith(subcategories: const []);
    }
  }

  Future<ProviderStore?> saveStore(StoreUpsertInput input) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final saved = await _repository.upsertStore(input);
      final products = await _repository.listProductsByStore(saved.id);
      state = state.copyWith(
        isSaving: false,
        store: saved,
        products: products,
      );
      return saved;
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to save store',
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(
        isSaving: false,
        errorMessage: 'Unable to save store profile.',
      );
      return null;
    }
  }

  Future<ProviderStore?> linkStoreById(String storeId) async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final store = await _repository.getStoreById(storeId.trim());
      if (store == null) {
        state = state.copyWith(
          isSaving: false,
          errorMessage: 'Store not found for this ID.',
        );
        return null;
      }
      final mine = await _repository.getMyStore();
      if (mine == null || mine.id != store.id) {
        state = state.copyWith(
          isSaving: false,
          errorMessage:
              'Store is not linked to your provider account. Use your own store ID.',
        );
        return null;
      }
      final products = await _repository.listProductsByStore(store.id);
      state = state.copyWith(
        isSaving: false,
        store: store,
        products: products,
      );
      return store;
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to link store by ID',
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(
        isSaving: false,
        errorMessage: 'Unable to link store.',
      );
      return null;
    }
  }

  Future<ProviderProduct?> saveProduct(ProviderProductInput input) async {
    final store = state.store;
    if (store == null) {
      state = state.copyWith(errorMessage: 'Create or link a store first.');
      return null;
    }
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final saved = await _repository.upsertProduct(input);
      final products = await _repository.listProductsByStore(store.id);
      state = state.copyWith(
        isSaving: false,
        products: products,
      );
      return saved;
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to save product',
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(
        isSaving: false,
        errorMessage: 'Unable to save product.',
      );
      return null;
    }
  }

  Future<bool> deleteProduct(String productId) async {
    final store = state.store;
    if (store == null) return false;
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      await _repository.deleteProduct(productId);
      final products = await _repository.listProductsByStore(store.id);
      state = state.copyWith(
        isSaving: false,
        products: products,
      );
      return true;
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to delete product',
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(
        isSaving: false,
        errorMessage: 'Unable to delete product.',
      );
      return false;
    }
  }
}
