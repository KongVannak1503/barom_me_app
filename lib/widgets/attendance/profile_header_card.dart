import 'package:flutter/material.dart';
import '../../models/employee.dart';
import '../../themes/app_colors.dart';
import '../common/skeleton.dart';
class ProfileHeaderCard extends StatelessWidget {
  final Employee? employee;
  final bool loading;

  /// Tapping the photo calls this (change photo); null = photo not tappable.
  final VoidCallback? onChangePhoto;

  /// A new photo is being uploaded: spinner over the photo, taps ignored.
  final bool photoUploading;

  /// Accessibility label for the tappable photo.
  final String? changePhotoLabel;

  const ProfileHeaderCard({
    super.key,
    required this.employee,
    this.loading = false,
    this.onChangePhoto,
    this.photoUploading = false,
    this.changePhotoLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final employee = this.employee;

    if (loading || employee == null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Card(
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: SkeletonShimmer(
              child: Row(
                children: [
                  SkeletonBox(width: 56, height: 56, radius: 28),
                  SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(width: 140, height: 16),
                      SizedBox(height: 8),
                      SkeletonBox(width: 90, height: 12),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final name = employee.displayName.trim();
    final nameKh = employee.nameKh?.trim();
    final position = employee.resolvedPosition?.trim();
    final branch = employee.branch?.name?.trim();
    final subtitle = [
      if (nameKh != null && nameKh.isNotEmpty) nameKh,
      if (position != null && position.isNotEmpty) position,
      if (branch != null && branch.isNotEmpty) branch,
    ].join('  ·  ');

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              _photo(context, employee, name),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _photo(BuildContext context, Employee employee, String name) {
    final avatar = _avatar(employee, name);
    final onTap = onChangePhoto;
    if (onTap == null) return avatar;
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: changePhotoLabel,
      child: InkWell(
        key: const Key('profile-photo-button'),
        customBorder: const CircleBorder(),
        onTap: photoUploading ? null : onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            avatar,
            if (photoUploading)
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(color: Colors.black38, shape: BoxShape.circle),
                  child: Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    ),
                  ),
                ),
              ),
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: scheme.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: Icon(Icons.photo_camera_outlined, size: 13, color: scheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _avatar(Employee employee, String name) {
    final url = employee.photoUrl;
    final ImageProvider? provider = url == null ? null : NetworkImage(url);
    if (provider == null) {
      return CircleAvatar(
        radius: 28,
        backgroundColor: AppColors.primary,
        child: Text(
          _initials(name),
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18),
        ),
      );
    }
    return CircleAvatar(
      radius: 28,
      backgroundColor: AppColors.primary,
      foregroundImage: provider,
      onForegroundImageError: (_, _) {},
      child: Text(
        _initials(name),
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18),
      ),
    );
  }

  static String _initials(String name) {
    final parts = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.take(2).toString().toUpperCase();
    return (parts.first.characters.first.toString() + parts.last.characters.first.toString()).toUpperCase();
  }
}
