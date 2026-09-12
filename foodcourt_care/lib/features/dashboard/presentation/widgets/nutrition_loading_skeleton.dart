import 'package:flutter/material.dart';
import '../../../../theme/app_theme.dart';
import '../../../home/presentation/widgets/home_skeleton.dart';

class NutritionLoadingSkeleton extends StatelessWidget {
  const NutritionLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.of(context).size.width;

    if (width > 900) {
      // Two-column layout for Tablet/Web (matches NutritionDashboardPage)
      return SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        physics: const AlwaysScrollableScrollPhysics(),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left Column (flex: 6)
            Expanded(
              flex: 6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildRecommendedIntakeCardSkeleton(),
                  const SizedBox(height: 20),
                  _buildMealTimelineCardSkeleton(),
                ],
              ),
            ),
            const SizedBox(width: 24),
            // Right Column (flex: 5)
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildNutritionHistoryCardSkeleton(),
                  const SizedBox(height: 20),
                  _buildHealthPatternInsightsCardSkeleton(),
                  const SizedBox(height: 20),
                  _buildRecommendationCardSkeleton(),
                ],
              ),
            ),
          ],
        ),
      );
    } else {
      // Single-column layout for Mobile (matches NutritionDashboardPage)
      return SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildRecommendedIntakeCardSkeleton(),
            const SizedBox(height: 16),
            _buildNutritionHistoryCardSkeleton(),
            const SizedBox(height: 16),
            _buildHealthPatternInsightsCardSkeleton(),
            const SizedBox(height: 16),
            _buildRecommendationCardSkeleton(),
            const SizedBox(height: 16),
            _buildMealTimelineCardSkeleton(),
            const SizedBox(height: 20),
          ],
        ),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // 1. Recommended Intake Card Skeleton (matches user's screenshot exactly)
  // ---------------------------------------------------------------------------
  Widget _buildRecommendedIntakeCardSkeleton() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.cardShadow,
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1.1 Date label on top-right
          Align(
            alignment: Alignment.centerRight,
            child: _shimmerBar(width: 120, height: 12, radius: 4),
          ),
          const SizedBox(height: 8),

          // 1.2 Title row: Info icon + "เกณฑ์เป้าหมายโภชนาการของคุณ"
          Row(
            children: [
              Shimmer(
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _shimmerBar(width: 190, height: 16, radius: 4),
            ],
          ),
          const SizedBox(height: 16),

          // 1.3 User stats box: เพศ, อายุ, ส่วนสูง, น้ำหนัก, ค่า BMI + การทำกิจกรรม
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFF3F4F6)),
            ),
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                // 5 columns of stats
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatColSkeleton(labelWidth: 26, valueWidth: 38),
                    _buildStatColSkeleton(labelWidth: 24, valueWidth: 36),
                    _buildStatColSkeleton(labelWidth: 36, valueWidth: 46),
                    _buildStatColSkeleton(labelWidth: 36, valueWidth: 44),
                    _buildStatColSkeleton(labelWidth: 40, valueWidth: 32),
                  ],
                ),
                const Divider(height: 20, color: Color(0xFFE5E7EB)),
                // Activity level row
                Row(
                  children: [
                    _shimmerBar(width: 76, height: 11, radius: 3),
                    const SizedBox(width: 8),
                    Expanded(child: _shimmerBar(height: 11, radius: 3)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 1.4 Profile Context Rows
          // Row 1: เป้าหมายสุขภาพ
          Row(
            children: [
              _shimmerIcon(Icons.flag_outlined),
              const SizedBox(width: 8),
              SizedBox(
                width: 92,
                child: _shimmerBar(width: 88, height: 12, radius: 3),
              ),
              const SizedBox(width: 8),
              _shimmerBar(width: 110, height: 13, radius: 3),
            ],
          ),
          const SizedBox(height: 12),

          // Row 2: โรคประจำตัว (with red pill badge)
          Row(
            children: [
              _shimmerIcon(Icons.medical_information_outlined),
              const SizedBox(width: 8),
              SizedBox(
                width: 92,
                child: _shimmerBar(width: 70, height: 12, radius: 3),
              ),
              const SizedBox(width: 8),
              _shimmerBadge(
                width: 135,
                height: 26,
                color: const Color(0xFFFEE2E2),
                borderColor: const Color(0xFFFECACA),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Row 3: การแพ้อาหาร (with orange pill badge)
          Row(
            children: [
              _shimmerIcon(Icons.warning_amber_rounded),
              const SizedBox(width: 8),
              SizedBox(
                width: 92,
                child: _shimmerBar(width: 65, height: 12, radius: 3),
              ),
              const SizedBox(width: 8),
              _shimmerBadge(
                width: 90,
                height: 26,
                color: const Color(0xFFFEF3C7),
                borderColor: const Color(0xFFFDE68A),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 1.5 Light green condition adjustment banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFBBF7D0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _shimmerBar(
                  width: 130,
                  height: 12,
                  radius: 3,
                  color: const Color(0xFF86EFAC),
                ),
                const SizedBox(height: 6),
                _shimmerBar(
                  width: double.infinity,
                  height: 11,
                  radius: 3,
                  color: const Color(0xFFBBF7D0),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // 1.6 Edit Profile Link on right
          Align(
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.edit_outlined,
                  size: 16,
                  color: Color(0xFFD1D5DB),
                ),
                const SizedBox(width: 6),
                _shimmerBar(width: 135, height: 12, radius: 3),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 1.7 Subtitle: "โภชนาการที่ได้รับวันนี้เทียบเป้าหมาย"
          _shimmerBar(width: 210, height: 13, radius: 4),
          const SizedBox(height: 10),

          // 1.8 2x3 Grid of 6 Progress Tiles
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 420;
              final tileWidth = isNarrow
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 10) / 2;

              final dotColors = [
                const Color(0xFFF58B1F), // Energy (Orange)
                const Color(0xFF3B82F6), // Protein (Blue)
                const Color(0xFFF59E0B), // Carbs (Amber)
                const Color(0xFF10B981), // Fat (Green)
                const Color(0xFFEC4899), // Sugar (Pink)
                const Color(0xFF6B7280), // Sodium (Gray)
              ];

              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: List.generate(
                  6,
                  (index) => _buildProgressTileSkeleton(
                    width: tileWidth,
                    dotColor: dotColors[index],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. Nutrition History Card Skeleton
  // ---------------------------------------------------------------------------
  Widget _buildNutritionHistoryCardSkeleton() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _shimmerIcon(Icons.insights_rounded),
              const SizedBox(width: 8),
              _shimmerBar(width: 130, height: 16, radius: 4),
            ],
          ),
          const SizedBox(height: 12),
          // Period selector chips (7, 14, 30 days)
          Row(
            children: [
              _shimmerBadge(width: 54, height: 28),
              const SizedBox(width: 8),
              _shimmerBadge(width: 60, height: 28),
              const SizedBox(width: 8),
              _shimmerBadge(width: 60, height: 28),
            ],
          ),
          const SizedBox(height: 16),
          // History summary metrics row
          Row(
            children: List.generate(
              3,
              (index) => Expanded(
                child: Container(
                  margin: EdgeInsets.only(right: index < 2 ? 8 : 0),
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFF3F4F6)),
                  ),
                  child: Column(
                    children: [
                      _shimmerBar(width: 40, height: 10, radius: 2),
                      const SizedBox(height: 6),
                      _shimmerBar(width: 55, height: 14, radius: 3),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Chart placeholder
          Container(
            height: 110,
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFF3F4F6)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _shimmerBar(width: 18, height: 40, radius: 4),
                _shimmerBar(width: 18, height: 75, radius: 4),
                _shimmerBar(width: 18, height: 50, radius: 4),
                _shimmerBar(width: 18, height: 90, radius: 4),
                _shimmerBar(width: 18, height: 60, radius: 4),
                _shimmerBar(width: 18, height: 80, radius: 4),
                _shimmerBar(width: 18, height: 45, radius: 4),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3. Health Pattern Insights Card Skeleton
  // ---------------------------------------------------------------------------
  Widget _buildHealthPatternInsightsCardSkeleton() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _shimmerIcon(Icons.health_and_safety_outlined),
              const SizedBox(width: 8),
              _shimmerBar(width: 180, height: 16, radius: 4),
            ],
          ),
          const SizedBox(height: 14),
          // Status badge header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                _shimmerCircle(size: 18),
                const SizedBox(width: 8),
                _shimmerBar(width: 140, height: 12, radius: 3),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Insight items
          _buildInsightRowSkeleton(),
          const SizedBox(height: 10),
          _buildInsightRowSkeleton(),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. Recommendation Card Skeleton
  // ---------------------------------------------------------------------------
  Widget _buildRecommendationCardSkeleton() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.cardShadow,
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _shimmerIcon(Icons.psychology_rounded),
              const SizedBox(width: 8),
              _shimmerBar(width: 160, height: 16, radius: 4),
            ],
          ),
          const SizedBox(height: 16),
          _buildRecommendationLineSkeleton(),
          const SizedBox(height: 10),
          _buildRecommendationLineSkeleton(),
          const SizedBox(height: 10),
          _buildRecommendationLineSkeleton(),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 5. Meal Timeline Card Skeleton
  // ---------------------------------------------------------------------------
  Widget _buildMealTimelineCardSkeleton() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.cardShadow,
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _shimmerIcon(Icons.restaurant_menu_rounded),
              const SizedBox(width: 8),
              _shimmerBar(width: 150, height: 16, radius: 4),
            ],
          ),
          const SizedBox(height: 16),
          // Meal categories
          _buildMealSectionSkeleton('มื้อเช้า', Icons.wb_sunny_rounded),
          const SizedBox(height: 12),
          _buildMealSectionSkeleton('มื้อกลางวัน', Icons.light_mode_rounded),
          const SizedBox(height: 12),
          _buildMealSectionSkeleton('มื้อเย็น', Icons.nights_stay_rounded),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Sub-widget helpers
  // ---------------------------------------------------------------------------
  Widget _buildStatColSkeleton({
    required double labelWidth,
    required double valueWidth,
  }) {
    return Column(
      children: [
        _shimmerBar(width: labelWidth, height: 10, radius: 2),
        const SizedBox(height: 4),
        _shimmerBar(width: valueWidth, height: 14, radius: 3),
      ],
    );
  }

  Widget _buildProgressTileSkeleton({
    required double width,
    required Color dotColor,
  }) {
    return SizedBox(
      width: width,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFF3F4F6)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: _shimmerBar(width: 65, height: 11, radius: 2)),
                const SizedBox(width: 6),
                _shimmerBar(width: 26, height: 11, radius: 2),
              ],
            ),
            const SizedBox(height: 6),
            _shimmerBar(width: 80, height: 13, radius: 3),
            const SizedBox(height: 8),
            Container(
              height: 4,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFE5E7EB),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInsightRowSkeleton() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _shimmerCircle(size: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _shimmerBar(width: 120, height: 12, radius: 2),
                const SizedBox(height: 4),
                _shimmerBar(width: double.infinity, height: 10, radius: 2),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationLineSkeleton() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 5),
          width: 6,
          height: 6,
          decoration: const BoxDecoration(
            color: AppTheme.primaryColor,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: _shimmerBar(height: 12, radius: 3)),
      ],
    );
  }

  Widget _buildMealSectionSkeleton(String title, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: const Color(0xFF9CA3AF)),
              const SizedBox(width: 6),
              _shimmerBar(width: 70, height: 12, radius: 2),
              const Spacer(),
              _shimmerBadge(width: 50, height: 20),
            ],
          ),
          const SizedBox(height: 8),
          _shimmerBar(width: double.infinity, height: 28, radius: 8),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Low-level shimmer primitives
  // ---------------------------------------------------------------------------
  Widget _shimmerBar({
    double? width,
    required double height,
    double radius = 4,
    Color? color,
  }) {
    return Shimmer(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: color ?? const Color(0xFFE5E7EB),
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }

  Widget _shimmerCircle({required double size, Color? color}) {
    return Shimmer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color ?? const Color(0xFFE5E7EB),
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  Widget _shimmerBadge({
    required double width,
    required double height,
    Color? color,
    Color? borderColor,
  }) {
    return Shimmer(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: color ?? const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(999),
          border: borderColor != null ? Border.all(color: borderColor) : null,
        ),
      ),
    );
  }

  Widget _shimmerIcon(IconData icon, {Color? color}) {
    return Shimmer(
      child: Icon(icon, size: 20, color: color ?? const Color(0xFFD1D5DB)),
    );
  }
}
