import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vektorkit_pro/core/utils/app_logger.dart';
import 'package:vektorkit_pro/features/provider/application/provider_state.dart';
import 'package:vektorkit_pro/features/provider/data/appsync_provider_repository.dart';
import 'package:vektorkit_pro/features/provider/domain/provider_repository.dart';

final providerDataRepositoryProvider = Provider<ProviderRepository>(
  (ref) => const AppSyncProviderRepository(),
);

final providerControllerProvider =
    StateNotifierProvider<ProviderController, ProviderState>(
      (ref) => ProviderController(ref.read(providerDataRepositoryProvider)),
    );

class ProviderController extends StateNotifier<ProviderState> {
  ProviderController(this._repository) : super(const ProviderState());

  final ProviderRepository _repository;

  Future<void> loadProfile() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final profile = await _repository.getCurrentProvider();
      state = state.copyWith(isLoading: false, profile: profile);
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to load provider profile',
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to load provider profile.',
      );
    }
  }

  Future<void> loadCategories() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final categories = await _repository.fetchCategories();
      state = state.copyWith(isLoading: false, categories: categories);
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to load categories',
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to load service categories.',
      );
    }
  }

  Future<void> loadSubcategories(String categoryId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final subcategories = await _repository.fetchSubcategories(categoryId);
      state = state.copyWith(isLoading: false, subcategories: subcategories);
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to load subcategories',
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to load subcategories.',
      );
    }
  }

  Future<bool> completeOnboarding({
    required String displayName,
    required String phone,
    required String area,
    required String bio,
    required List<String> selectedCategoryIds,
    required List<String> selectedSubcategoryIds,
    double? lat,
    double? lng,
    String? profileImageKey,
    String? verificationNotes,
    String? idDocumentPath,
    String? proofOfAddressPath,
    String? verificationStatus,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      AppLogger.info('Submitting provider onboarding');
      await _repository.upsertProviderProfile(
        displayName: displayName,
        phone: phone,
        area: area,
        bio: bio,
        categoryIds: selectedCategoryIds,
        subcategoryIds: selectedSubcategoryIds,
        lat: lat,
        lng: lng,
        profileImageKey: profileImageKey,
        verificationNotes: verificationNotes,
        idDocumentPath: idDocumentPath,
        proofOfAddressPath: proofOfAddressPath,
        verificationStatus: verificationStatus,
      );
      state = state.copyWith(isSubmitting: false);
      AppLogger.info('Provider onboarding saved');
      await loadProfile();
      return true;
    } catch (error, stackTrace) {
      AppLogger.error(
        'Provider onboarding failed',
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Unable to save provider onboarding.',
      );
      return false;
    }
  }

  Future<bool> updateProfile({
    required String displayName,
    required String phone,
    required String area,
    required String bio,
    required List<String> selectedCategoryIds,
    required List<String> selectedSubcategoryIds,
    double? lat,
    double? lng,
    String? profileImageKey,
    String? verificationNotes,
    String? idDocumentPath,
    String? proofOfAddressPath,
    String? verificationStatus,
  }) async {
    return completeOnboarding(
      displayName: displayName,
      phone: phone,
      area: area,
      bio: bio,
      selectedCategoryIds: selectedCategoryIds,
      selectedSubcategoryIds: selectedSubcategoryIds,
      lat: lat,
      lng: lng,
      profileImageKey: profileImageKey,
      verificationNotes: verificationNotes,
      idDocumentPath: idDocumentPath,
      proofOfAddressPath: proofOfAddressPath,
      verificationStatus: verificationStatus,
    );
  }

  Future<bool> withdrawOnboarding() async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      await _repository.deleteCurrentProviderProfile();
      state = state.copyWith(isSubmitting: false);
      await loadProfile();
      return true;
    } catch (error, stackTrace) {
      AppLogger.error(
        'Withdraw onboarding failed',
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Unable to reset onboarding.',
      );
      return false;
    }
  }
}
