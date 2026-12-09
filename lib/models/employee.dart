import '../services/api_constants.dart';

class Employee {
  final int id;
  final int? companyId;
  final int? userId;
  final String? employeeId;
  final String? firstNameEn;
  final String? lastNameEn;
  final String? nameEn;
  final String? nameKh;
  final String? gender;
  final String? position;
  final String? positionName;
  final int? branchId;
  final String? profileImage;

  /// Full photo URL from the API (newer servers); see [photoUrl].
  final String? profileImageUrl;
  final Branch? branch;

  const Employee({
    required this.id,
    this.companyId,
    this.userId,
    this.employeeId,
    this.firstNameEn,
    this.lastNameEn,
    this.nameEn,
    this.nameKh,
    this.gender,
    this.position,
    this.positionName,
    this.branchId,
    this.profileImage,
    this.profileImageUrl,
    this.branch,
  });

  /// The photo to show, or null: the server's full URL when it sends one,
  /// otherwise the stored path joined to the storage base (older servers).
  String? get photoUrl {
    final full = profileImageUrl?.trim();
    if (full != null && full.isNotEmpty) return full;
    final path = profileImage?.trim();
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('http')) return path;
    final base = ApiConstants.storageBaseUrl.replaceFirst(RegExp(r'/+$'), '');
    return '$base/${path.replaceFirst(RegExp(r'^/+'), '')}';
  }

  /// This employee with a new photo (after an upload).
  Employee withPhoto({required String? path, String? url}) => Employee(
        id: id,
        companyId: companyId,
        userId: userId,
        employeeId: employeeId,
        firstNameEn: firstNameEn,
        lastNameEn: lastNameEn,
        nameEn: nameEn,
        nameKh: nameKh,
        gender: gender,
        position: position,
        positionName: positionName,
        branchId: branchId,
        profileImage: path,
        profileImageUrl: url,
        branch: branch,
      );

  String get displayName => nameEn ?? '${firstNameEn ?? ''} ${lastNameEn ?? ''}'.trim();
  String? get resolvedPosition => positionName ?? position;

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      id: json['id'] as int,
      companyId: json['company_id'] as int?,
      userId: json['user_id'] as int?,
      employeeId: json['employee_id'] as String?,
      firstNameEn: json['first_name_en'] as String?,
      lastNameEn: json['last_name_en'] as String?,
      nameEn: json['name_en'] as String?,
      nameKh: json['name_kh'] as String?,
      gender: json['gender'] as String?,
      position: _parsePosition(json['position']),
      positionName: json['position_name'] as String?,
      branchId: json['branch_id'] as int?,
      profileImage: json['profile_image'] as String?,
      profileImageUrl: json['profile_image_url'] as String?,
      branch: json['branch'] != null
          ? Branch.fromJson(json['branch'] as Map<String, dynamic>)
          : null,
    );
  }

  static String? _parsePosition(dynamic value) {
    if (value is String) return value;
    if (value is Map) return value['name'] as String?;
    return null;
  }
}

class Branch {
  final int id;
  final int? companyId;
  final String? name;
  final double? latitude;
  final double? longitude;
  final int? radiusMeters;

  const Branch({
    required this.id,
    this.companyId,
    this.name,
    this.latitude,
    this.longitude,
    this.radiusMeters,
  });

  static double? _parseNum(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  factory Branch.fromJson(Map<String, dynamic> json) {
    return Branch(
      id: json['id'] as int,
      companyId: json['company_id'] as int?,
      name: json['name'] as String?,
      latitude: _parseNum(json['latitude']),
      longitude: _parseNum(json['longitude']),
      radiusMeters: (json['radius_meters'] as num?)?.toInt(),
    );
  }
}
