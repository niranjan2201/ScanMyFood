import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:read_the_label/core/constants/app_constants.dart';
import 'package:read_the_label/models/health_condition.dart';
import 'package:read_the_label/theme/app_colors.dart';
import 'package:read_the_label/theme/app_text_styles.dart';
import 'package:read_the_label/viewmodels/daily_intake_view_model.dart';
import 'package:read_the_label/viewmodels/user_view_model.dart';

class MicronutrientHighlightsCard extends StatelessWidget {
  const MicronutrientHighlightsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final intakeVm = context.watch<DailyIntakeViewModel>();
    final userProfile = context.select((UserViewModel vm) => vm.userProfile);
    final List<HealthCondition> conditions = userProfile?.healthConditions ?? const [];

    double iron = 0.0;
    double calcium = 0.0;
    double potassium = 0.0;
    double vitaminC = 0.0;
    double vitaminD = 0.0;

    final records = intakeVm.dailyIntake ?? const [];
    if (records.isNotEmpty) {
      for (final r in records) {
        iron += r.ironValue;
        calcium += r.calciumValue;
        potassium += r.potassiumValue;
        vitaminC += r.vitaminCValue;
        vitaminD += r.vitaminDValue;
      }
    } else if (intakeVm.totalNutrients != null) {
      iron = intakeVm.totalNutrients![AppConstants.iron]?.quantity.value ?? 0.0;
      calcium = intakeVm.totalNutrients![AppConstants.calcium]?.quantity.value ?? 0.0;
      potassium = intakeVm.totalNutrients![AppConstants.potassium]?.quantity.value ?? 0.0;
      vitaminC = intakeVm.totalNutrients![AppConstants.vitaminC]?.quantity.value ?? 0.0;
      vitaminD = intakeVm.totalNutrients![AppConstants.vitaminD]?.quantity.value ?? 0.0;
    }

    final conditionNames = conditions.map((c) => c.name).toList();
    String? conditionMatchFor(String nutrient) {
      for (final name in conditionNames) {
        final lower = name.toLowerCase();
        if (nutrient == 'Iron' &&
            (lower.contains('anemia') ||
                lower.contains('fatigue') ||
                lower.contains('iron'))) {
          return name;
        }
        if (nutrient == 'Calcium' &&
            (lower.contains('osteop') ||
                lower.contains('bone') ||
                lower.contains('thyroid') ||
                lower.contains('pcos'))) {
          return name;
        }
        if (nutrient == 'Potassium' &&
            (lower.contains('hypertens') ||
                lower.contains('pressure') ||
                lower.contains('heart') ||
                lower.contains('cardio'))) {
          return name;
        }
        if (nutrient == 'Vitamin D' &&
            (lower.contains('diabetes') ||
                lower.contains('bone') ||
                lower.contains('osteop') ||
                lower.contains('pcos') ||
                lower.contains('immunity'))) {
          return name;
        }
        if (nutrient == 'Vitamin C' &&
            (lower.contains('anemia') || lower.contains('immunity'))) {
          return name;
        }
      }
      return null;
    }

    final items = [
      _MicroItem(
        name: 'Iron',
        value: iron,
        goal: 18.0,
        unit: 'mg',
        color: Colors.redAccent,
        conditionTag: conditionMatchFor('Iron'),
      ),
      _MicroItem(
        name: 'Calcium',
        value: calcium,
        goal: 1000.0,
        unit: 'mg',
        color: Colors.tealAccent,
        conditionTag: conditionMatchFor('Calcium'),
      ),
      _MicroItem(
        name: 'Potassium',
        value: potassium,
        goal: 3500.0,
        unit: 'mg',
        color: AppColors.amberOrange,
        conditionTag: conditionMatchFor('Potassium'),
      ),
      _MicroItem(
        name: 'Vitamin C',
        value: vitaminC,
        goal: 90.0,
        unit: 'mg',
        color: AppColors.secondaryGreen,
        conditionTag: conditionMatchFor('Vitamin C'),
      ),
      _MicroItem(
        name: 'Vitamin D',
        value: vitaminD,
        goal: 20.0,
        unit: 'mcg',
        color: Colors.amberAccent,
        conditionTag: conditionMatchFor('Vitamin D'),
      ),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Micronutrient Highlights',
                style: AppTextStyles.heading3Bold.copyWith(
                  color: AppColors.primaryWhite,
                ),
              ),
              if (conditionNames.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryGreen.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${conditionNames.length} health focus',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.secondaryGreen,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            conditionNames.isEmpty
                ? 'Daily Iron, Calcium, Potassium & Vitamin intake'
                : 'Tailored for ${conditionNames.join(', ')}',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.secondaryLabel,
            ),
          ),
          const SizedBox(height: 16),
          ...items.map((item) {
            final pct = (item.value / item.goal).clamp(0.0, 1.0);
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Text(
                            item.name,
                            style: AppTextStyles.bodyMediumBold.copyWith(
                              color: AppColors.primaryWhite,
                            ),
                          ),
                          if (item.conditionTag != null) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: item.color.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Key for ${item.conditionTag}',
                                style: AppTextStyles.caption.copyWith(
                                  color: item.color,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        '${item.value.toStringAsFixed(1)} / ${item.goal.toInt()} ${item.unit}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.secondaryLabel,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: pct,
                      minHeight: 6,
                      backgroundColor: Colors.white.withValues(alpha: 0.08),
                      valueColor: AlwaysStoppedAnimation<Color>(item.color),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _MicroItem {
  final String name;
  final double value;
  final double goal;
  final String unit;
  final Color color;
  final String? conditionTag;

  const _MicroItem({
    required this.name,
    required this.value,
    required this.goal,
    required this.unit,
    required this.color,
    this.conditionTag,
  });
}
