import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';

/// Displays the expense distribution pie chart and its legend.
class PieChartCard extends StatelessWidget {
  final Map<String, double> categoryTotals;
  final Widget emptyState;
  const PieChartCard(
      {super.key, required this.categoryTotals, required this.emptyState});

  @override
  Widget build(BuildContext context) {
    if (categoryTotals.isEmpty) {
      return emptyState;
    }
    return Card(
      child: Padding(
        padding: EdgeInsets.all(Responsive.padding(context)),
        child: Column(
          children: [
            Text(
              'Expense Distribution',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            SizedBox(height: Responsive.spacing2(context)),
            SizedBox(
              height: Responsive.getChartDimensions(context),
              child: PieChart(
                PieChartData(
                  sections: _createPieChartSections(context, categoryTotals),
                  sectionsSpace: 2,
                  centerSpaceRadius: 40,
                  pieTouchData: PieTouchData(),
                ),
              ),
            ),
            SizedBox(height: Responsive.spacing(context)),
            PieChartLegend(categoryTotals: categoryTotals),
          ],
        ),
      ),
    );
  }

  List<PieChartSectionData> _createPieChartSections(
    BuildContext context,
    Map<String, double> categoryTotals,
  ) {
    final colors = AppTheme.chartColors;
    final total =
        categoryTotals.values.fold(0.0, (sum, amount) => sum + amount);
    return categoryTotals.entries.map((entry) {
      final index = categoryTotals.keys.toList().indexOf(entry.key);
      final percentage = (entry.value / total) * 100;
      return PieChartSectionData(
        color: colors[index % colors.length],
        value: entry.value,
        title: '${percentage.toStringAsFixed(1)}%',
        radius: Responsive.isTablet(context) ? 130 : 100,
        titleStyle: TextStyle(
          fontSize: Responsive.small(context),
          fontWeight: FontWeight.bold,
          color: AppTheme.primaryColor,
        ),
      );
    }).toList();
  }
}

class PieChartLegend extends StatelessWidget {
  final Map<String, double> categoryTotals;
  const PieChartLegend({super.key, required this.categoryTotals});

  @override
  Widget build(BuildContext context) {
    final colors = AppTheme.chartColors;
    return Wrap(
      spacing: Responsive.spacing(context),
      runSpacing: Responsive.smallSpacing(context),
      children: categoryTotals.entries.map((entry) {
        final index = categoryTotals.keys.toList().indexOf(entry.key);
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: Responsive.iconSize(context) * 0.3,
              height: Responsive.iconSize(context) * 0.3,
              color: colors[index % colors.length],
            ),
            SizedBox(width: Responsive.smallSpacing(context)),
            Text(
              entry.key,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        );
      }).toList(),
    );
  }
}
