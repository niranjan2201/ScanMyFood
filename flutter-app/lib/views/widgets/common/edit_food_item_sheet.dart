import 'package:flutter/material.dart';
import 'package:read_the_label/core/constants/app_constants.dart';
import 'package:read_the_label/models/food_item.dart';
import 'package:read_the_label/theme/app_colors.dart';
import 'package:read_the_label/theme/app_text_styles.dart';
import 'package:read_the_label/utils/nutrient_utils.dart';

/// Opens a modal bottom sheet allowing the user to edit a food item's gram weight
/// and toggle between Raw and Cooked preparation states before saving.
Future<void> showEditFoodItemSheet(
  BuildContext context, {
  required FoodItem item,
  required void Function(double quantity, String preparationState) onSave,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _EditFoodItemSheet(item: item, onSave: onSave),
  );
}

class _EditFoodItemSheet extends StatefulWidget {
  final FoodItem item;
  final void Function(double quantity, String preparationState) onSave;

  const _EditFoodItemSheet({
    required this.item,
    required this.onSave,
  });

  @override
  State<_EditFoodItemSheet> createState() => _EditFoodItemSheetState();
}

class _EditFoodItemSheetState extends State<_EditFoodItemSheet> {
  late final TextEditingController _qtyController;
  late String _prepState;
  double _currentQty = 100.0;

  @override
  void initState() {
    super.initState();
    _currentQty = widget.item.quantity.value > 0 ? widget.item.quantity.value : 100.0;
    final initialQtyStr = _currentQty % 1 == 0
        ? _currentQty.toInt().toString()
        : _currentQty.toStringAsFixed(1);
    _qtyController = TextEditingController(text: initialQtyStr);

    final rawState = (widget.item.preparationState ?? 'COOKED').toUpperCase();
    _prepState = rawState == 'RAW' ? 'RAW' : 'COOKED';
  }

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
  }

  void _adjustQty(double delta) {
    final next = (_currentQty + delta).clamp(1.0, 5000.0);
    setState(() {
      _currentQty = next;
      _qtyController.text =
          next % 1 == 0 ? next.toInt().toString() : next.toStringAsFixed(1);
    });
  }

  FoodItem get _previewItem => widget.item.copyWithQuantityAndState(
        _currentQty,
        newPreparationState: _prepState,
      );

  @override
  Widget build(BuildContext context) {
    final preview = _previewItem;
    final previewCals =
        NutrientUtils.getNutrientValue(preview, AppConstants.calories).round();
    final previewProtein =
        NutrientUtils.getNutrientValue(preview, AppConstants.protein).toStringAsFixed(1);
    final previewCarbs =
        NutrientUtils.getNutrientValue(preview, AppConstants.totalCarbohydrate).toStringAsFixed(1);
    final previewFat =
        NutrientUtils.getNutrientValue(preview, AppConstants.totalFat).toStringAsFixed(1);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(
            top: BorderSide(color: AppColors.divider, width: 1),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              widget.item.name,
              style: AppTextStyles.heading2.copyWith(color: AppColors.primaryWhite),
            ),
            const SizedBox(height: 6),
            Text(
              '$previewCals kcal  •  P ${previewProtein}g  •  C ${previewCarbs}g  •  F ${previewFat}g',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.secondaryGreen,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Preparation State',
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _StateChip(
                    label: 'Cooked',
                    selected: _prepState == 'COOKED',
                    onTap: () => setState(() => _prepState = 'COOKED'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StateChip(
                    label: 'Raw',
                    selected: _prepState == 'RAW',
                    onTap: () => setState(() => _prepState = 'RAW'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Weight (${widget.item.quantity.unit})',
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _qtyController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: AppTextStyles.heading3.copyWith(color: AppColors.primaryWhite),
              onChanged: (val) {
                final parsed = double.tryParse(val.trim());
                if (parsed != null && parsed > 0) {
                  setState(() => _currentQty = parsed);
                }
              },
              decoration: InputDecoration(
                suffixText: widget.item.quantity.unit,
                suffixStyle: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
                filled: true,
                fillColor: AppColors.inputBackground,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.divider),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.divider),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.secondaryGreen, width: 2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _QuickDeltaButton(label: '-50g', onTap: () => _adjustQty(-50)),
                _QuickDeltaButton(label: '-25g', onTap: () => _adjustQty(-25)),
                _QuickDeltaButton(label: '+25g', onTap: () => _adjustQty(25)),
                _QuickDeltaButton(label: '+50g', onTap: () => _adjustQty(50)),
              ],
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.secondaryGreen,
                  foregroundColor: AppColors.primaryBlack,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  final parsed = double.tryParse(_qtyController.text.trim());
                  if (parsed != null && parsed > 0) {
                    widget.onSave(parsed, _prepState);
                  }
                  Navigator.of(context).pop();
                },
                child: Text(
                  'Apply Changes',
                  style: AppTextStyles.bodyLargeBold.copyWith(
                    color: AppColors.primaryBlack,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StateChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _StateChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.secondaryGreen.withValues(alpha: 0.18)
              : AppColors.inputBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.secondaryGreen : AppColors.divider,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: AppTextStyles.bodyMediumBold.copyWith(
              color: selected ? AppColors.secondaryGreen : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickDeltaButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickDeltaButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: AppColors.divider),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      ),
      onPressed: onTap,
      child: Text(
        label,
        style: AppTextStyles.bodyMedium.copyWith(color: AppColors.primaryWhite),
      ),
    );
  }
}
