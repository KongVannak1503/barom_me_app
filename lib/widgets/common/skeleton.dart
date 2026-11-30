import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

/// Grey placeholders with a moving shine, shown where content will appear while
/// it loads for the first time (later opens show the saved content instead).

/// Wraps placeholders in the shine. Colours follow the light / dark theme.
class SkeletonShimmer extends StatelessWidget {
  final Widget child;
  const SkeletonShimmer({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Loading',
      child: Shimmer.fromColors(
        baseColor: scheme.surfaceContainerHighest,
        highlightColor: scheme.surface,
        child: child,
      ),
    );
  }
}

/// One grey block (a line of text, an avatar, a button).
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;
  const SkeletonBox({super.key, this.width, this.height = 14, this.radius = 6});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        // Solid colour: Shimmer paints over it.
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// A list of [count] rows shaped like a card: icon, two lines, a badge.
class SkeletonList extends StatelessWidget {
  final int count;
  final EdgeInsetsGeometry padding;
  final bool card;
  const SkeletonList({
    super.key,
    this.count = 5,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    this.card = true,
  });

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: const [
          SkeletonBox(width: 40, height: 40, radius: 20),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 150, height: 14),
                SizedBox(height: 8),
                SkeletonBox(width: 100, height: 11),
              ],
            ),
          ),
          SizedBox(width: 12),
          SkeletonBox(width: 56, height: 22, radius: 11),
        ],
      ),
    );
    // The shine paints over everything inside it, so cards stay outside and
    // only the grey blocks shine.
    return Padding(
      padding: padding,
      child: Column(
        children: List.generate(
          count,
          (_) => card
              ? Card(margin: const EdgeInsets.only(bottom: 10), child: SkeletonShimmer(child: row))
              : Column(children: [SkeletonShimmer(child: row), const Divider(height: 1)]),
        ),
      ),
    );
  }
}
