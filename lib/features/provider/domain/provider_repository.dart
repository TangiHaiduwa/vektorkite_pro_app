import 'package:vektorkit_pro/features/provider/domain/provider_profile.dart';

abstract class ProviderRepository {
  Future<ProviderProfile?> getCurrentProvider();
  Future<bool> hasCurrentProviderProfile();
  Future<List<ServiceCategoryOption>> fetchCategories();
  Future<List<ServiceSubcategoryOption>> fetchSubcategories(String categoryId);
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
  });
  Future<void> deleteCurrentProviderProfile();
  Future<String?> getCurrentUserRole();
  Future<void> ensureProviderUserProfile();
}
