import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:doan_appqlthuchi/core/theme/app_colors.dart';
import 'package:doan_appqlthuchi/features/dashboard/data/models/transaction_model.dart';
import 'package:doan_appqlthuchi/features/dashboard/data/services/transaction_service.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({Key? key}) : super(key: key);

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  final TransactionService _txService = TransactionService();
  int _selectedFilterIndex = 1; // 0: Tuần này, 1: Tháng này, 2: Tất cả
  int _touchedPieIndex = -1;

  String _getCategoryName(CategoryType type) {
    switch (type) {
      case CategoryType.Food:
        return 'Ăn uống';
      case CategoryType.Rent:
        return 'Tiền nhà';
      case CategoryType.Shopping:
        return 'Mua sắm';
      case CategoryType.Salary:
        return 'Lương';
      case CategoryType.Entertainment:
        return 'Giải trí';
      case CategoryType.Other:
        return 'Khác';
    }
  }

  Color _getCategoryColor(CategoryType type) {
    switch (type) {
      case CategoryType.Food:
        return Colors.orange;
      case CategoryType.Rent:
        return Colors.blue;
      case CategoryType.Shopping:
        return Colors.purple;
      case CategoryType.Salary:
        return Colors.green;
      case CategoryType.Entertainment:
        return Colors.redAccent;
      case CategoryType.Other:
        return Colors.teal;
    }
  }

  @override
  Widget build(BuildContext context) {
    final formatCurrency = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg(context),
      body: StreamBuilder<List<TransactionModel>>(
        stream: _txService.getTransactionsStream(),
        builder: (context, snapshot) {
          final allTransactions = snapshot.data ?? [];

          // Lọc theo mốc thời gian
          final now = DateTime.now();
          final filteredTransactions = allTransactions.where((tx) {
            if (_selectedFilterIndex == 0) {
              // Tuần này (7 ngày gần nhất)
              return tx.date.isAfter(now.subtract(const Duration(days: 7)));
            } else if (_selectedFilterIndex == 1) {
              // Tháng này
              return tx.date.month == now.month && tx.date.year == now.year;
            }
            return true; // Tất cả
          }).toList();

          final double totalIncome = filteredTransactions
              .where((tx) => tx.isIncome)
              .fold(0.0, (sum, tx) => sum + tx.amount);

          final double totalExpense = filteredTransactions
              .where((tx) => !tx.isIncome)
              .fold(0.0, (sum, tx) => sum + tx.amount);

          final double netSavings = totalIncome - totalExpense;
          final double savingsRate = totalIncome > 0
              ? ((netSavings / totalIncome) * 100).clamp(0.0, 100.0)
              : 0.0;

          // Gom nhóm chi tiêu theo danh mục
          final Map<CategoryType, double> categoryExpenses = {};
          for (var tx in filteredTransactions.where((t) => !t.isIncome)) {
            categoryExpenses[tx.category] =
                (categoryExpenses[tx.category] ?? 0.0) + tx.amount;
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Thống kê & Báo cáo',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: AppColors.txtPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Phân tích chi tiết dòng tiền và tỷ lệ chi tiêu.',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(value: 0, label: Text('7 ngày')),
                          ButtonSegment(value: 1, label: Text('Tháng này')),
                          ButtonSegment(value: 2, label: Text('Tất cả')),
                        ],
                        selected: {_selectedFilterIndex},
                        onSelectionChanged: (newSelection) {
                          setState(() {
                            _selectedFilterIndex = newSelection.first;
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Thẻ tóm tắt các chỉ số chính (Responsive không bị tràn)
                Row(
                  children: [
                    Expanded(
                      child: _buildSummaryCard(
                        title: 'Tổng thu nhập',
                        amount: formatCurrency.format(totalIncome),
                        color: Colors.green,
                        icon: Icons.arrow_upward,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildSummaryCard(
                        title: 'Tổng chi tiêu',
                        amount: formatCurrency.format(totalExpense),
                        color: Colors.red,
                        icon: Icons.arrow_downward,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildSavingsCard(savingsRate, formatCurrency.format(netSavings)),
                const SizedBox(height: 24),

                // Biểu đồ tròn phân bố chi tiêu (Pie Chart)
                Container(
                  padding: const EdgeInsets.all(24.0),
                  decoration: BoxDecoration(
                    color: AppColors.card(context),
                    borderRadius: BorderRadius.circular(16.0),
                    border: Border.all(color: AppColors.border(context)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Cơ cấu chi tiêu theo Danh mục',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (categoryExpenses.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(40.0),
                          child: Center(
                            child: Text(
                              'Chưa có dữ liệu chi tiêu trong kỳ này.',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),
                        )
                      else
                        Row(
                          children: [
                            // Biểu đồ tròn PieChart
                            Expanded(
                              flex: 3,
                              child: SizedBox(
                                height: 220,
                                child: PieChart(
                                  PieChartData(
                                    pieTouchData: PieTouchData(
                                      touchCallback: (event, pieTouchResponse) {
                                        setState(() {
                                          if (!event
                                                  .isInterestedForInteractions ||
                                              pieTouchResponse == null ||
                                              pieTouchResponse
                                                      .touchedSection ==
                                                  null) {
                                            _touchedPieIndex = -1;
                                            return;
                                          }
                                          _touchedPieIndex = pieTouchResponse
                                              .touchedSection!
                                              .touchedSectionIndex;
                                        });
                                      },
                                    ),
                                    sectionsSpace: 3,
                                    centerSpaceRadius: 40,
                                    sections: _buildPieSections(
                                      categoryExpenses,
                                      totalExpense,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 24),
                            // Danh sách chú thích tỷ lệ %
                            Expanded(
                              flex: 2,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: categoryExpenses.entries.map((entry) {
                                  final percent = totalExpense > 0
                                      ? (entry.value / totalExpense * 100)
                                      : 0.0;
                                  final color = _getCategoryColor(entry.key);
                                  return Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 4),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 12,
                                          height: 12,
                                          decoration: BoxDecoration(
                                            color: color,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            _getCategoryName(entry.key),
                                            style: const TextStyle(fontSize: 13),
                                          ),
                                        ),
                                        Text(
                                          '${percent.toStringAsFixed(1)}%',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Biểu đồ cột so sánh Thu - Chi (Bar Chart)
                Container(
                  padding: const EdgeInsets.all(24.0),
                  decoration: BoxDecoration(
                    color: AppColors.card(context),
                    borderRadius: BorderRadius.circular(16.0),
                    border: Border.all(color: AppColors.border(context)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'So sánh Thu nhập vs Chi tiêu',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 200,
                        child: BarChart(
                          BarChartData(
                            alignment: BarChartAlignment.spaceAround,
                            maxY: (totalIncome > totalExpense
                                        ? totalIncome
                                        : totalExpense) *
                                    1.2 +
                                1000,
                            barTouchData: BarTouchData(enabled: true),
                            titlesData: FlTitlesData(
                              leftTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              rightTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              topTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (value, meta) {
                                    if (value == 0) {
                                      return const Padding(
                                        padding: EdgeInsets.only(top: 8.0),
                                        child: Text(
                                          'Thu nhập',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.green,
                                          ),
                                        ),
                                      );
                                    } else {
                                      return const Padding(
                                        padding: EdgeInsets.only(top: 8.0),
                                        child: Text(
                                          'Chi tiêu',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.red,
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                ),
                              ),
                            ),
                            gridData: const FlGridData(show: false),
                            borderData: FlBorderData(show: false),
                            barGroups: [
                              BarChartGroupData(
                                x: 0,
                                barRods: [
                                  BarChartRodData(
                                    toY: totalIncome,
                                    color: Colors.green,
                                    width: 38,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ],
                              ),
                              BarChartGroupData(
                                x: 1,
                                barRods: [
                                  BarChartRodData(
                                    toY: totalExpense,
                                    color: Colors.red,
                                    width: 38,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  List<PieChartSectionData> _buildPieSections(
    Map<CategoryType, double> categoryExpenses,
    double totalExpense,
  ) {
    int index = 0;
    return categoryExpenses.entries.map((entry) {
      final isTouched = index == _touchedPieIndex;
      final radius = isTouched ? 65.0 : 55.0;
      final percent =
          totalExpense > 0 ? (entry.value / totalExpense * 100) : 0.0;
      final color = _getCategoryColor(entry.key);
      index++;

      return PieChartSectionData(
        color: color,
        value: entry.value,
        title: '${percent.toStringAsFixed(0)}%',
        radius: radius,
        titleStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();
  }

  Widget _buildSummaryCard({
    required String title,
    required String amount,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 14),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amount,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSavingsCard(double savingsRate, String netSavings) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.savings_outlined, color: AppColors.primary, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Tỷ lệ tích lũy & Tiết kiệm',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              Text(
                '${savingsRate.toStringAsFixed(1)}%',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (savingsRate / 100).clamp(0.0, 1.0),
              backgroundColor: Colors.grey.shade200,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Số dư ròng: $netSavings',
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
