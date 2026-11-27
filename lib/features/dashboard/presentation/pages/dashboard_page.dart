import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:doan_appqlthuchi/core/theme/app_colors.dart';
import 'package:doan_appqlthuchi/core/services/user_session_service.dart';
import 'package:doan_appqlthuchi/features/dashboard/data/models/transaction_model.dart';
import 'package:doan_appqlthuchi/features/dashboard/data/services/transaction_service.dart';
import 'package:doan_appqlthuchi/features/dashboard/presentation/widgets/transaction_item.dart';
import 'package:doan_appqlthuchi/features/dashboard/presentation/widgets/add_transaction_dialog.dart';

class DashboardPage extends StatefulWidget {
  final Function(int)? onNavigate;

  const DashboardPage({Key? key, this.onNavigate}) : super(key: key);

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final TransactionService _txService = TransactionService();
  String _displayName = UserSessionService().currentUsername;

  @override
  void initState() {
    super.initState();
    _loadDisplayName();
  }

  Future<void> _loadDisplayName() async {
    final prefs = await SharedPreferences.getInstance();
    final session = UserSessionService();
    final saved = prefs.getString(session.userKey('profile_name'));
    if (mounted) {
      setState(() {
        _displayName = (saved != null && saved.isNotEmpty)
            ? saved
            : session.currentUsername;
      });
    }
  }

  void _showTransactionForm(BuildContext context) async {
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
      body: StreamBuilder<List<TransactionModel>>(
        stream: _txService.getTransactionsStream(),
        builder: (context, snapshot) {
          final transactions = snapshot.data ?? [];
          final double totalIncome = transactions
              .where((tx) => tx.isIncome)
              .fold(0.0, (sum, tx) => sum + tx.amount);
          final double totalExpense = transactions
              .where((tx) => !tx.isIncome)
              .fold(0.0, (sum, tx) => sum + tx.amount);
          final double currentBalance = totalIncome - totalExpense;

          return SingleChildScrollView(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Text(
              'Tổng quan',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: AppColors.txtPrimary(context),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Xin chào, $_displayName',
              style: const TextStyle(
                  fontSize: 16, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 32),

            // Thẻ Tổng số dư
            Container(
              padding: const EdgeInsets.all(24.0),
              decoration: BoxDecoration(
                color: AppColors.card(context),
                border: Border.all(color: AppColors.border(context)),
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Số dư hiện tại',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    formatCurrency.format(currentBalance),
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: AppColors.txtPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Divider(color: AppColors.border(context), height: 1),
                  const SizedBox(height: 24),

                  // Thống kê thu chi động
                  Wrap(
                    spacing: 32,
                    runSpacing: 16,
                    children: [
                      _buildSummaryItem(
                        icon: Icons.arrow_upward,
                        iconColor: Colors.green,
                        label: 'Tổng thu tháng này',
                        amount: formatCurrency.format(totalIncome),
                      ),
                      _buildSummaryItem(
                        icon: Icons.arrow_downward,
                        iconColor: Colors.red,
                        label: 'Tổng chi tháng này',
                        amount: formatCurrency.format(totalExpense),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Nút thao tác nhanh chuyển trang
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildQuickActionBtn(
                    Icons.bar_chart,
                    'Thống kê',
                    () => widget.onNavigate?.call(7),
                  ),
                  const SizedBox(width: 12),
                  _buildQuickActionBtn(
                    Icons.account_balance_wallet_outlined,
                    'Ví tiền',
                    () => widget.onNavigate?.call(8),
                  ),
                  const SizedBox(width: 12),
                  _buildQuickActionBtn(
                    Icons.group_outlined,
                    'Chia tiền',
                    () => widget.onNavigate?.call(9),
                  ),
                  const SizedBox(width: 12),
                  _buildQuickActionBtn(
                    Icons.pie_chart_outline,
                    'Ngân sách',
                    () => widget.onNavigate?.call(6),
                  ),
                  const SizedBox(width: 12),
                  _buildQuickActionBtn(
                    Icons.savings_outlined,
                    'Tiết kiệm',
                    () => widget.onNavigate?.call(1),
                  ),
                  const SizedBox(width: 12),
                  _buildQuickActionBtn(
                    Icons.calendar_today_outlined,
                    'Nhắc nhở',
                    () => widget.onNavigate?.call(2),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 48),

            // Giao dịch gần đây & Nút Thêm giao dịch
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 12,
              children: [
                Text(
                  'Giao dịch gần đây',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.txtPrimary(context),
                  ),
                ),
                Wrap(
                  spacing: 16,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () {
                        widget.onNavigate?.call(5);
                      },
                      child: const Text(
                        'Xem tất cả',
                        style: TextStyle(color: AppColors.textPrimary),
                      ),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () => _showTransactionForm(context),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Thêm giao dịch'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Danh sách giao dịch động từ Firebase
            Container(
              decoration: BoxDecoration(
                color: AppColors.card(context),
                border: Border.all(color: AppColors.border(context)),
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: snapshot.connectionState == ConnectionState.waiting
                  ? const Padding(
                      padding: EdgeInsets.all(32.0),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : transactions.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(32.0),
                          child: Center(
                            child: Text(
                              'Chưa có giao dịch nào.\nBấm "+ Thêm giao dịch" để lưu vào Firebase!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: transactions.take(5).length,
                          separatorBuilder: (context, index) =>
                              Divider(color: Colors.grey.shade200, height: 1),
                          itemBuilder: (context, index) {
                            final tx = transactions[index];
                            final formattedDate =
                                "${tx.date.day.toString().padLeft(2, '0')}/${tx.date.month.toString().padLeft(2, '0')}/${tx.date.year}";

                            return TransactionItem(
                              title: tx.title,
                              time: formattedDate,
                              amount: tx.amount,
                              isIncome: tx.isIncome,
                              icon: tx.categoryIcon,
                              iconBackgroundColor: tx.categoryColor.withValues(
                                alpha: 0.1,
                              ),
                              imagePath: tx.imagePath,
                            );
                          },
                        ),
            ),
          ],
        ),
      );
    },
  ),
);
  }

  Widget _buildSummaryItem({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String amount,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: iconColor.withValues(alpha: 0.5)),
          ),
          child: Icon(icon, color: iconColor, size: 16),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              amount,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.txtPrimary(context),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActionBtn(
    IconData icon,
    String label,
    VoidCallback onPressed,
  ) {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.txtPrimary(context),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        side: BorderSide(color: AppColors.border(context)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }
}
