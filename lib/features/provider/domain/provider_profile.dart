class ProviderProfile {
  const ProviderProfile({
    required this.id,
    required this.displayName,
    required this.bio,
    required this.phone,
    required this.email,
    required this.serviceAreaText,
    required this.verificationStatus,
    required this.isVerified,
    required this.lat,
    required this.lng,
    required this.profileImageKey,
    required this.verificationNotes,
    required this.idDocumentPath,
    required this.proofOfAddressPath,
    required this.categoryIds,
    required this.subcategoryIds,
  });

  final String id;
  final String displayName;
  final String bio;
  final String phone;
  final String email;
  final String serviceAreaText;
  final String verificationStatus;
  final bool isVerified;
  final double? lat;
  final double? lng;
  final String? profileImageKey;
  final String? verificationNotes;
  final String? idDocumentPath;
  final String? proofOfAddressPath;
  final List<String> categoryIds;
  final List<String> subcategoryIds;

  bool get canAcceptJobs => isVerified || verificationStatus == 'VERIFIED';
}

class ServiceCategoryOption {
  const ServiceCategoryOption({
    required this.id,
    required this.name,
  });

  final String id;
  final String name;
}

class ServiceSubcategoryOption {
  const ServiceSubcategoryOption({
    required this.id,
    required this.categoryId,
    required this.name,
  });

  final String id;
  final String categoryId;
  final String name;
}
