import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:read_the_label/theme/app_colors.dart';
import 'package:read_the_label/theme/app_text_styles.dart';
import 'package:read_the_label/viewmodels/daily_intake_view_model.dart';

class WaterTrackerCard extends StatelessWidget {
  const WaterTrackerCard({super.key});

  @override
  Widget build(BuildContext context) {
    final waterMl = context.select((DailyIntakeViewModel vm) => vm.waterMl);
    final waterGoalMl =
        context.select((DailyIntakeViewModel vm) => vm.waterGoalMl);
    final progress = waterGoalMl > 0 ? (waterMl / waterGoalMl).clamp(0.0, 1.0) : 0.0;
    final liters = (waterMl / 1000.0).toStringAsFixed(2);
    final goalLiters = (waterGoalMl / 1000.0).toStringAsFixed(1);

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
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.lightBlueAccent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.water_drop_rounded,
                      color: Colors.lightBlueAccent,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hydration',
                        style: AppTextStyles.heading3Bold.copyWith(
                          color: AppColors.primaryWhite,
                        ),
                      ),
                      Text(
                        '$liters L / $goalLiters L ($waterMl ml)',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.secondaryLabel,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Text(
                '${(progress * 100).round()}%',
                style: AppTextStyles.bodyLargeBold.copyWith(
                  color: Colors.lightBlueAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.08),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.lightBlueAccent),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _WaterActionChip(
                label: '-250 ml',
                isPrimary: false,
                onTap: () => context.read<DailyIntakeViewModel>().addWater(-250),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _WaterActionChip(
                  label: '+250 ml (Glass)',
                  isPrimary: true,
                  onTap: () => context.read<DailyIntakeViewModel>().addWater(250),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _WaterActionChip(
                  label: '+500 ml (Bottle)',
                  isPrimary: true,
                  onTap: () => context.read<DailyIntakeViewModel>().addWater(500),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WaterActionChip extends StatelessWidget {
  final String label;
  final bool isPrimary;
  final VoidCallback onTap;

  const _WaterActionChip({
    required this.label,
    required this.isPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: isPrimary
              ? Colors.lightBlueAccent.withValues(alpha: 0.16)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isPrimary
                ? Colors.lightBlueAccent.withValues(alpha: 0.45)
                : Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: isPrimary ? Colors.lightBlueAccent : AppColors.secondaryLabel,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}
