import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:read_the_label/theme/app_colors.dart';
import 'package:read_the_label/theme/app_text_styles.dart';
import 'package:read_the_label/viewmodels/daily_intake_view_model.dart';

class WeeklyMonthlyTrendCard extends StatefulWidget {
  const WeeklyMonthlyTrendCard({super.key});

  @override
  State<WeeklyMonthlyTrendCard> createState() => _WeeklyMonthlyTrendCardState();
}

class _WeeklyMonthlyTrendCardState extends State<WeeklyMonthlyTrendCard> {
  int _selectedDays = 7; // 7 or 30
  bool _showProtein = false; // false = Calories, true = Protein

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<DailyIntakeViewModel>().ensureTrendRangeLoaded(_selectedDays);
      }
    });
  }

  void _selectDays(int days) {
    if (_selectedDays == days) return;
    setState(() => _selectedDays = days);
    context.read<DailyIntakeViewModel>().ensureTrendRangeLoaded(days);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DailyIntakeViewModel>();
    final points = vm.getTrendData(_selectedDays);
    final isLoading = vm.isTrendLoading;

    final double caloriesGoal = vm.calorieGoal > 0 ? vm.calorieGoal : 2000.0;
    final double proteinGoal = vm.proteinGoal > 0 ? vm.proteinGoal : 50.0;
    final double goal = _showProtein ? proteinGoal : caloriesGoal;

    final loggedDays = points
        .where((p) => (_showProtein ? p.protein : p.calories) > 0)
        .toList();
    final double avgValue = loggedDays.isEmpty
        ? 0.0
        : loggedDays
                .map((p) => _showProtein ? p.protein : p.calories)
                .reduce((a, b) => a + b) /
            loggedDays.length;

    final int consistentDays = points.where((p) {
      final val = _showProtein ? p.protein : p.calories;
      if (val <= 0) return false;
      if (_showProtein) {
        return val >= proteinGoal * 0.8;
      }
      return val >= caloriesGoal * 0.75 && val <= caloriesGoal * 1.15;
    }).length;

    double maxY = goal * 1.25;
    for (final p in points) {
      final v = _showProtein ? p.protein : p.calories;
      if (v * 1.15 > maxY) maxY = v * 1.15;
    }
    if (maxY <= 0) maxY = _showProtein ? 100.0 : 2500.0;

    final Color activeColor =
        _showProtein ? AppColors.secondaryGreen : AppColors.sunsetOrange;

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
          // Header + 7D / 30D Switch
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Progress Trends',
                    style: AppTextStyles.heading3Bold.copyWith(
                      color: AppColors.primaryWhite,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$consistentDays/$_selectedDays days on target',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.secondaryLabel,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _RangePill(
                      label: '7D',
                      selected: _selectedDays == 7,
                      onTap: () => _selectDays(7),
                    ),
                    _RangePill(
                      label: '30D',
                      selected: _selectedDays == 30,
                      onTap: () => _selectDays(30),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Metric Toggle + Average Readout
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  _MetricChip(
                    label: 'Calories',
                    selected: !_showProtein,
                    color: AppColors.sunsetOrange,
                    onTap: () => setState(() => _showProtein = false),
                  ),
                  const SizedBox(width: 8),
                  _MetricChip(
                    label: 'Protein',
                    selected: _showProtein,
                    color: AppColors.secondaryGreen,
                    onTap: () => setState(() => _showProtein = true),
                  ),
                ],
              ),
              Text(
                _showProtein
                    ? 'Avg ${avgValue.toStringAsFixed(0)}g / day'
                    : 'Avg ${avgValue.toStringAsFixed(0)} kcal / day',
                style: AppTextStyles.bodySmall.copyWith(
                  color: activeColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Chart Area
          SizedBox(
            height: 170,
            child: isLoading && loggedDays.isEmpty
                ? const Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : BarChart(
                    BarChartData(
                      maxY: maxY,
                      minY: 0,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: math.max(1.0, maxY / 3),
                        getDrawingHorizontalLine: (value) => FlLine(
                          color: Colors.white.withValues(alpha: 0.06),
                          strokeWidth: 1,
                        ),
                      ),
                      extraLinesData: ExtraLinesData(
                        horizontalLines: [
                          HorizontalLine(
                            y: goal,
                            color: activeColor.withValues(alpha: 0.45),
                            strokeWidth: 1.2,
                            dashArray: [5, 5],
                            label: HorizontalLineLabel(
                              show: true,
                              alignment: Alignment.topRight,
                              style: TextStyle(
                                color: activeColor.withValues(alpha: 0.85),
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                              labelResolver: (_) => _showProtein
                                  ? 'Goal ${goal.round()}g'
                                  : 'Goal ${goal.round()}',
                            ),
                          ),
                        ],
                      ),
                      borderData: FlBorderData(show: false),
                      barTouchData: BarTouchData(
                        enabled: true,
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipColor: (_) => Colors.black87,
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            final pt = points[group.x.toInt()];
                            final dateStr = DateFormat('MMM d').format(pt.date);
                            final valStr = _showProtein
                                ? '${pt.protein.toStringAsFixed(1)} g'
                                : '${pt.calories.toStringAsFixed(0)} kcal';
                            return BarTooltipItem(
                              '$dateStr\n$valStr',
                              const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            );
                          },
                        ),
                      ),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 38,
                            interval: math.max(1.0, maxY / 2),
                            getTitlesWidget: (val, meta) {
                              if (val == 0) {
                                return const SizedBox.shrink();
                              }
                              return Text(
                                val >= 1000
                                    ? '${(val / 1000).toStringAsFixed(1)}k'
                                    : val.toInt().toString(),
                                style: const TextStyle(
                                  color: AppColors.secondaryLabel,
                                  fontSize: 10,
                                ),
                              );
                            },
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 22,
                            getTitlesWidget: (val, meta) {
                              final idx = val.toInt();
                              if (idx < 0 || idx >= points.length) {
                                return const SizedBox.shrink();
                              }
                              final d = points[idx].date;
                              if (_selectedDays == 7) {
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    DateFormat('E').format(d).substring(0, 1),
                                    style: const TextStyle(
                                      color: AppColors.secondaryLabel,
                                      fontSize: 11,
                                    ),
                                  ),
                                );
                              }
                              // 30D: show every 5th day + last day
                              if (idx % 5 == 0 || idx == points.length - 1) {
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    DateFormat('d').format(d),
                                    style: const TextStyle(
                                      color: AppColors.secondaryLabel,
                                      fontSize: 10,
                                    ),
                                  ),
                                );
                              }
                              return const SizedBox.shrink();
                            },
                          ),
                        ),
                      ),
                      barGroups: List.generate(points.length, (idx) {
                        final v = _showProtein
                            ? points[idx].protein
                            : points[idx].calories;
                        return BarChartGroupData(
                          x: idx,
                          barRods: [
                            BarChartRodData(
                              toY: v,
                              width: _selectedDays == 7 ? 16 : 5,
                              borderRadius: BorderRadius.circular(4),
                              color: v > 0
                                  ? activeColor
                                  : Colors.white.withValues(alpha: 0.08),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _RangePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _RangePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? Colors.white.withValues(alpha: 0.16) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            color: selected ? AppColors.primaryWhite : AppColors.secondaryLabel,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _MetricChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.18)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? color : Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            color: selected ? color : AppColors.secondaryLabel,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
