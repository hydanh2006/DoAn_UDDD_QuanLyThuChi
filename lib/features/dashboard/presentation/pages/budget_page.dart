import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:doan_appqlthuchi/core/theme/app_colors.dart';
import 'package:doan_appqlthuchi/features/dashboard/data/models/budget_model.dart';
import 'package:doan_appqlthuchi/features/dashboard/data/models/transaction_model.dart';
import 'package:doan_appqlthuchi/features/dashboard/data/services/budget_service.dart';
import 'package:doan_appqlthuchi/features/dashboard/data/services/transaction_service.dart';
import 'package:doan_appqlthuchi/features/dashboard/presentation/widgets/add_transaction_dialog.dart';
import 'package:doan_appqlthuchi/features/dashboard/presentation/widgets/add_budget_dialog.dart';

export 'package:doan_appqlthuchi/features/dashboard/data/models/budget_model.dart';

String getCategoryName(CategoryType type) {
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

class BudgetPage extends StatefulWidget {
  const BudgetPage({Key? key}) : super(key: key);

  @override
  State<BudgetPage> createState() => _BudgetPageState();
}

class _BudgetPageState extends State<BudgetPage> {
  final TransactionService _txService = TransactionService();
  final BudgetService _budgetService = BudgetService();
  String _selectedTab = 'Tháng này';

  @override
  void initState() {
    super.initState();
    _budgetService.loadBudgets();
  }

  void _showAddBudgetDialog({BudgetModel? editBudget}) {
    showDialog(
      context: context,
      builder: (context) => AddBudgetDialog(budgetToEdit: editBudget),
    ).then((result) async {
      if (result != null && result is BudgetModel) {
        await _budgetService.saveBudget(result);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                editBudget != null
                    ? 'Đã cập nhật ngân sách & ngưỡng cảnh báo.'
                    : 'Đã lưu ngân sách mới. Hệ thống sẽ tự động cảnh báo khi vượt mức!',
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    });
  }

  void _openAddTransactionDialog() async {
    final result = await showDialog<TransactionModel>(
      context: context,
      builder: (context) => const AddTransactionDialog(),
    );

    if (result != null) {
      await _txService.addTransaction(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final formatCurrency = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg(context),
      body: ValueListenableBuilder<List<BudgetModel>>(
        valueListenable: _budgetService.budgetsNotifier,
        builder: (context, budgets, _) {
          return StreamBuilder<List<TransactionModel>>(
            stream: _txService.getTransactionsStream(),
            builder: (context, snapshot) {
              final transactions = snapshot.data ?? [];

              double calculateSpent(CategoryType category) {
                return transactions
                    .where((tx) => !tx.isIncome && tx.category == category)
                    .fold(0.0, (sum, tx) => sum + tx.amount);
              }

              double totalLimit =
                  budgets.fold(0.0, (sum, b) => sum + b.limitAmount);
              double totalSpent = budgets.fold(
                0.0,
                (sum, b) => sum + calculateSpent(b.category),
              );
              double overallProgress = totalLimit > 0
                  ? (totalSpent / totalLimit).clamp(0.0, 1.0)
                  : 0.0;

              return SingleChildScrollView(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Ngân sách',
                                style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Đặt giới hạn chi tiêu và theo dõi mức độ tuân thủ ngân sách của bạn.',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: () => _showAddBudgetDialog(),
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Thêm ngân sách'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8.0),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Bộ lọc Tabs
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildTabButton(
                          'Tháng này',
                          _selectedTab == 'Tháng này',
                          () => setState(() => _selectedTab = 'Tháng này'),
                        ),
                        _buildTabButton(
                          'Tháng trước',
                          _selectedTab == 'Tháng trước',
                          () => setState(() => _selectedTab = 'Tháng trước'),
                        ),
                        _buildTabButton(
                          'Tùy chỉnh',
                          _selectedTab == 'Tùy chỉnh',
                          () => setState(() => _selectedTab = 'Tùy chỉnh'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Thẻ Tổng quan Ngân sách
                    Container(
                      padding: const EdgeInsets.all(24.0),
                      decoration: BoxDecoration(
                        color: AppColors.card(context),
                        borderRadius: BorderRadius.circular(12.0),
                        border: Border.all(color: AppColors.border(context)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Tổng ngân sách',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    '${formatCurrency.format(totalSpent)} / ${formatCurrency.format(totalLimit)}',
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.txtPrimary(context),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                '${(overallProgress * 100).toStringAsFixed(0)}%',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: overallProgress > 0.8
                                      ? Colors.red
                                      : AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          LinearProgressIndicator(
                            value: overallProgress,
                            minHeight: 8,
                            backgroundColor: Colors.grey.shade200,
                            color: overallProgress > 0.8
                                ? Colors.red
                                : AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Danh sách ngân sách theo danh mục
                    if (budgets.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(48),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: const Center(
                          child: Text(
                            'Chưa có ngân sách nào được thiết lập.\nBấm "+ Thêm ngân sách" để bắt đầu theo dõi!',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: budgets.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 16),
                        itemBuilder: (context, index) {
                          final budget = budgets[index];
                          final spent = calculateSpent(budget.category);
                          final progress = budget.limitAmount > 0
                              ? (spent / budget.limitAmount).clamp(0.0, 1.0)
                              : 0.0;
                          final isOverBudget = spent > budget.limitAmount;
                          final isNearWarning =
                              spent >= budget.limitAmount * (budget.warningPercent / 100);

                          final tempTx = TransactionModel(
                            id: '',
                            title: '',
                            amount: 0,
                            isIncome: false,
                            category: budget.category,
                            date: DateTime.now(),
                          );

                          return Container(
                            padding: const EdgeInsets.all(20.0),
                            decoration: BoxDecoration(
                              color: AppColors.card(context),
                              borderRadius: BorderRadius.circular(12.0),
                              border: Border.all(
                                color: isOverBudget
                                    ? Colors.red.shade400
                                    : isNearWarning
                                        ? Colors.orange.shade300
                                        : AppColors.border(context),
                                width: isOverBudget ? 1.5 : 1,
                              ),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(12.0),
                                      decoration: BoxDecoration(
                                        color: isOverBudget
                                            ? Colors.red.withValues(alpha: 0.1)
                                            : tempTx.categoryColor
                                                .withValues(alpha: 0.1),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        tempTx.categoryIcon,
                                        color: isOverBudget
                                            ? Colors.red
                                            : tempTx.categoryColor,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  getCategoryName(
                                                      budget.category),
                                                  style: TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.bold,
                                                    color: AppColors.txtPrimary(
                                                        context),
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                              if (isOverBudget) ...[
                                                const SizedBox(width: 8),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 2,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: Colors.red.shade50,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6),
                                                    border: Border.all(
                                                      color:
                                                          Colors.red.shade200,
                                                    ),
                                                  ),
                                                  child: const Text(
                                                    'VƯỢT MỨC',
                                                    style: TextStyle(
                                                      color: Colors.red,
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Hạn mức: ${formatCurrency.format(budget.limitAmount)} • Báo động: ${budget.warningPercent}%',
                                            style: const TextStyle(
                                              fontSize: 13,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      padding: const EdgeInsets.all(6),
                                      constraints: const BoxConstraints(),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 20,
                                        color: Colors.grey,
                                      ),
                                      onPressed: () => _showAddBudgetDialog(
                                          editBudget: budget),
                                    ),
                                    const SizedBox(width: 4),
                                    IconButton(
                                      padding: const EdgeInsets.all(6),
                                      constraints: const BoxConstraints(),
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 20,
                                        color: Colors.redAccent,
                                      ),
                                      onPressed: () async {
                                        await _budgetService
                                            .deleteBudget(budget.id);
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Đã chi: ${formatCurrency.format(spent)}',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: isOverBudget
                                            ? Colors.red
                                            : AppColors.txtPrimary(context),
                                      ),
                                    ),
                                    Text(
                                      '${(spent / (budget.limitAmount > 0 ? budget.limitAmount : 1) * 100).toStringAsFixed(0)}% đã dùng',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: isOverBudget
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        color: isOverBudget
                                            ? Colors.red
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 6,
                                  backgroundColor: Colors.grey.shade200,
                                  color: isOverBudget
                                      ? Colors.red
                                      : isNearWarning
                                          ? Colors.orange
                                          : AppColors.primary,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: _openAddTransactionDialog,
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text(
                            'Thêm chi phí',
                            style: TextStyle(color: AppColors.textPrimary),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildTabButton(String title, bool isSelected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.1)
              : Colors.white,
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.grey.shade300,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isSelected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
