import 'package:vektorkit_pro/features/provider/domain/provider_profile.dart';

class ProviderState {
  const ProviderState({
    this.isLoading = false,
    this.isSubmitting = false,
    this.errorMessage,
    this.profile,
    this.categories = const [],
    this.subcategories = const [],
  });

  final bool isLoading;
  final bool isSubmitting;
  final String? errorMessage;
  final ProviderProfile? profile;
  final List<ServiceCategoryOption> categories;
  final List<ServiceSubcategoryOption> subcategories;

  ProviderState copyWith({
    bool? isLoading,
    bool? isSubmitting,
    String? errorMessage,
    ProviderProfile? profile,
    List<ServiceCategoryOption>? categories,
    List<ServiceSubcategoryOption>? subcategories,
    bool clearError = false,
  }) {
    return ProviderState(
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      profile: profile ?? this.profile,
      categories: categories ?? this.categories,
      subcategories: subcategories ?? this.subcategories,
    );
  }
}
