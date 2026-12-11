import 'package:flutter/material.dart';
import 'package:read_the_label/theme/app_colors.dart';
import 'package:read_the_label/theme/app_text_styles.dart';

/// Displays whether a food item's nutrition values come from a verified database
/// (e.g., IFCT 2017, USDA FoodData Central, Open Food Facts) or an AI estimate.
class DataSourceBadge extends StatelessWidget {
  final String? dataSource;
  final bool uncertaintyFlag;

  const DataSourceBadge({
    super.key,
    required this.dataSource,
    this.uncertaintyFlag = false,
  });

  bool get _isVerified {
    final ds = (dataSource ?? '').toUpperCase();
    return ds == 'DATABASE_STORE' ||
        ds == 'IFCT_2017' ||
        ds == 'USDA_FDC' ||
        ds == 'OPEN_FOOD_FACTS' ||
        ds == 'KATORI' ||
        ds == 'PACKAGED_LABEL';
  }

  String get _label {
    final ds = (dataSource ?? '').toUpperCase();
    switch (ds) {
      case 'IFCT_2017':
        return 'Verified • IFCT';
      case 'USDA_FDC':
        return 'Verified • USDA';
      case 'OPEN_FOOD_FACTS':
        return 'Verified • OpenFoodFacts';
      case 'PACKAGED_LABEL':
        return 'Verified • Label';
      case 'DATABASE_STORE':
        return 'Verified • IFCT/USDA';
      case 'AI_ESTIMATE':
        return 'AI Estimate';
      case 'ESTIMATED_BASELINE':
        return 'Estimated Baseline';
      default:
        return uncertaintyFlag ? 'AI Estimate' : 'Verified DB';
    }
  }

  @override
  Widget build(BuildContext context) {
    if ((dataSource == null || dataSource!.isEmpty) && !uncertaintyFlag) {
      return const SizedBox.shrink();
    }

    final verified = _isVerified;
    final Color color =
        verified ? AppColors.secondaryGreen : Colors.amberAccent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withValues(alpha: 0.45),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            verified ? Icons.verified_outlined : Icons.auto_awesome_outlined,
            size: 12,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            _label,
            style: AppTextStyles.caption.copyWith(
              color: color,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
