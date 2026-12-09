import 'package:dio/dio.dart';

import '../services/barom_api.dart';

/// The new photo after an upload: the stored path and, from newer servers,
/// the full URL to show.
class ProfilePhotoResult {
  final String path;
  final String? url;
  const ProfilePhotoResult({required this.path, this.url});
}

class ProfileRepository {
  final BaromApi _api;

  ProfileRepository({BaromApi? api}) : _api = api ?? BaromApi();

  /// Uploads [filePath] as the signed-in employee's profile photo.
  /// DioException propagates; the caller shows the message.
  Future<ProfilePhotoResult> uploadPhoto(String filePath, {String? fileName}) async {
    final form = FormData.fromMap({
      'image': await MultipartFile.fromFile(filePath, filename: fileName),
    });
    final response = await _api.dio.post(
      '/my-profile/image',
      data: form,
      options: Options(sendTimeout: const Duration(seconds: 60), receiveTimeout: const Duration(seconds: 60)),
    );
    final data = (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    return ProfilePhotoResult(
      path: data['profile_image'] as String,
      url: data['profile_image_url'] as String?,
    );
  }
}
