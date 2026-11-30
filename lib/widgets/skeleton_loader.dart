import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Animated pulsing placeholder block used for skeleton loading states.
class SkeletonBox extends StatefulWidget {
  final double? width;
  final double height;
  final double borderRadius;
  final BoxShape shape;

  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 10,
    this.shape = BoxShape.rectangle,
  });

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Color?> _colorAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);

    _colorAnimation = ColorTween(
      begin: const Color(0xFFE2E8F0),
      end: const Color(0xFFF1F5F9),
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _colorAnimation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: _colorAnimation.value,
            shape: widget.shape,
            borderRadius: widget.shape == BoxShape.circle
                ? null
                : BorderRadius.circular(widget.borderRadius),
          ),
        );
      },
    );
  }
}

/// Skeleton matching the featured operation card on HomeScreen.
class FeaturedOperationSkeleton extends StatelessWidget {
  const FeaturedOperationSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(19),
              topRight: Radius.circular(19),
            ),
            child: SkeletonBox(
              width: double.infinity,
              height: 108,
              borderRadius: 0,
            ),
          ),
          Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 110, height: 11, borderRadius: 6),
                SizedBox(height: 8),
                SkeletonBox(width: 220, height: 18, borderRadius: 6),
                SizedBox(height: 12),
                SkeletonBox(width: 180, height: 12, borderRadius: 6),
                SizedBox(height: 6),
                SkeletonBox(width: 160, height: 12, borderRadius: 6),
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1, color: AppColors.border),
                ),
                Row(
                  children: [
                    SkeletonBox(width: 74, height: 24, borderRadius: 99),
                    Spacer(),
                    SkeletonBox(width: 82, height: 14, borderRadius: 6),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Skeleton matching a single Operation card on OperationsScreen.
class OperationCardSkeleton extends StatelessWidget {
  const OperationCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SkeletonBox(width: 44, height: 44, borderRadius: 14),
              Spacer(),
              SkeletonBox(width: 68, height: 24, borderRadius: 99),
            ],
          ),
          SizedBox(height: 14),
          SkeletonBox(width: 96, height: 11, borderRadius: 6),
          SizedBox(height: 6),
          SkeletonBox(width: 230, height: 18, borderRadius: 6),
          SizedBox(height: 12),
          SkeletonBox(width: 195, height: 12, borderRadius: 6),
          SizedBox(height: 7),
          SkeletonBox(width: 170, height: 12, borderRadius: 6),
          SizedBox(height: 14),
          Row(
            children: [
              SkeletonBox(width: 86, height: 24, borderRadius: 8),
              SizedBox(width: 8),
              SkeletonBox(width: 72, height: 24, borderRadius: 8),
            ],
          ),
          SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: SkeletonBox(height: 6, borderRadius: 99),
              ),
              SizedBox(width: 12),
              SkeletonBox(width: 86, height: 12, borderRadius: 6),
            ],
          ),
          SizedBox(height: 14),
          SkeletonBox(width: double.infinity, height: 44, borderRadius: 14),
        ],
      ),
    );
  }
}

/// Skeleton matching OperationDetailScreen.
class OperationDetailSkeleton extends StatelessWidget {
  const OperationDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 110, height: 24, borderRadius: 99),
              SizedBox(height: 14),
              SkeletonBox(width: 240, height: 22, borderRadius: 8),
              SizedBox(height: 12),
              SkeletonBox(width: double.infinity, height: 13, borderRadius: 6),
              SizedBox(height: 6),
              SkeletonBox(width: 210, height: 13, borderRadius: 6),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 120, height: 11, borderRadius: 6),
              SizedBox(height: 16),
              _DetailRowSkeleton(),
              Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1, color: AppColors.border),
              ),
              _DetailRowSkeleton(),
              Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1, color: AppColors.border),
              ),
              _DetailRowSkeleton(),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 110, height: 11, borderRadius: 6),
              SizedBox(height: 12),
              Row(
                children: [
                  SkeletonBox(width: 96, height: 30, borderRadius: 99),
                  SizedBox(width: 8),
                  SkeletonBox(width: 84, height: 30, borderRadius: 99),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const SkeletonBox(width: double.infinity, height: 48, borderRadius: 14),
      ],
    );
  }
}

class _DetailRowSkeleton extends StatelessWidget {
  const _DetailRowSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        SkeletonBox(width: 36, height: 36, borderRadius: 10),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 70, height: 10, borderRadius: 5),
              SizedBox(height: 5),
              SkeletonBox(width: 190, height: 14, borderRadius: 6),
            ],
          ),
        ),
      ],
    );
  }
}

/// Skeleton matching MyTasksScreen (featured duty card + upcoming item).
class MyTasksSkeleton extends StatelessWidget {
  const MyTasksSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 110, height: 22, borderRadius: 99),
                SizedBox(height: 12),
                SkeletonBox(width: 220, height: 19, borderRadius: 6),
                SizedBox(height: 12),
                SkeletonBox(width: 190, height: 12, borderRadius: 6),
                SizedBox(height: 7),
                SkeletonBox(width: 165, height: 12, borderRadius: 6),
                SizedBox(height: 16),
                SkeletonBox(
                  width: double.infinity,
                  height: 56,
                  borderRadius: 14,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SkeletonBox(width: 140, height: 17, borderRadius: 6),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: const Row(
              children: [
                SkeletonBox(width: 48, height: 54, borderRadius: 12),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(width: 170, height: 15, borderRadius: 6),
                      SizedBox(height: 6),
                      SkeletonBox(width: 130, height: 12, borderRadius: 6),
                      SizedBox(height: 6),
                      SkeletonBox(width: 100, height: 11, borderRadius: 6),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Skeleton matching skill chips while loading on RegisterScreen.
class SkillChipsSkeleton extends StatelessWidget {
  const SkillChipsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        SkeletonBox(width: 104, height: 34, borderRadius: 99),
        SkeletonBox(width: 128, height: 34, borderRadius: 99),
        SkeletonBox(width: 92, height: 34, borderRadius: 99),
        SkeletonBox(width: 116, height: 34, borderRadius: 99),
        SkeletonBox(width: 88, height: 34, borderRadius: 99),
      ],
    );
  }
}

/// Skeleton matching ProfileScreen while user profile is loading.
class ProfileSkeleton extends StatelessWidget {
  const ProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              SkeletonBox(width: 60, height: 60, shape: BoxShape.circle),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 160, height: 18, borderRadius: 6),
                    SizedBox(height: 6),
                    SkeletonBox(width: 130, height: 12, borderRadius: 6),
                    SizedBox(height: 6),
                    SkeletonBox(width: 100, height: 12, borderRadius: 6),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const SkeletonBox(width: double.infinity, height: 54, borderRadius: 16),
          const SizedBox(height: 14),
          const SkeletonBox(width: double.infinity, height: 76, borderRadius: 18),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: const SkillChipsSkeleton(),
          ),
          const SizedBox(height: 20),
          const SkeletonBox(width: double.infinity, height: 180, borderRadius: 18),
        ],
      ),
    );
  }
}
