import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:doan_appqlthuchi/core/services/cloud_sync_service.dart';
import 'package:doan_appqlthuchi/core/services/user_session_service.dart';
import 'package:doan_appqlthuchi/features/dashboard/data/models/budget_model.dart';
import 'package:doan_appqlthuchi/features/dashboard/data/models/transaction_model.dart';
import 'package:doan_appqlthuchi/features/notifications/data/notification_store.dart';

class BudgetService {
  static final BudgetService _instance = BudgetService._internal();
  factory BudgetService() => _instance;
  BudgetService._internal() {
    loadBudgets();
  }

  String get _storageKey => UserSessionService().userKey('app_budgets_list');
  final ValueNotifier<List<BudgetModel>> budgetsNotifier =
      ValueNotifier<List<BudgetModel>>([]);

  List<BudgetModel> get budgets => budgetsNotifier.value;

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

  /// Tải danh sách ngân sách từ Cloud / SharedPreferences
  Future<void> loadBudgets() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cloudDoc = await CloudSyncService().loadUserDoc('budgets');
      if (cloudDoc != null && cloudDoc['items'] is List) {
        final list = (cloudDoc['items'] as List)
            .map((e) => BudgetModel.fromMap(e as Map<String, dynamic>))
            .toList();
        budgetsNotifier.value = list;
        await prefs.setString(
            _storageKey, jsonEncode(list.map((e) => e.toMap()).toList()));
        return;
      }

      final String? jsonStr = prefs.getString(_storageKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(jsonStr);
        final list = decoded
            .map((e) => BudgetModel.fromMap(e as Map<String, dynamic>))
            .toList();
        budgetsNotifier.value = list;
        await CloudSyncService().saveUserDoc(
            'budgets', {'items': list.map((e) => e.toMap()).toList()});
        return;
      }
    } catch (e) {
      debugPrint('Error loading budgets: $e');
    }

    // Ngân sách mặc định mẫu
    final defaultBudgets = [
      BudgetModel(
        id: '1',
        category: CategoryType.Food,
        limitAmount: 1000000,
        period: 'Hàng tháng',
        startDate: DateTime(DateTime.now().year, DateTime.now().month, 1),
        endDate: DateTime(DateTime.now().year, DateTime.now().month + 1, 0),
        warningPercent: 80,
      ),
    ];
    budgetsNotifier.value = defaultBudgets;
    await _saveToPrefs();
  }

  /// Thêm hoặc cập nhật ngân sách
  Future<void> saveBudget(BudgetModel budget) async {
    final list = List<BudgetModel>.from(budgetsNotifier.value);
    final index = list.indexWhere((b) => b.id == budget.id);
    if (index != -1) {
      list[index] = budget;
    } else {
      list.insert(0, budget);
    }
    budgetsNotifier.value = list;
    await _saveToPrefs();
  }

  /// Xóa ngân sách
  Future<void> deleteBudget(String id) async {
    final list = List<BudgetModel>.from(budgetsNotifier.value);
    list.removeWhere((b) => b.id == id);
    budgetsNotifier.value = list;
    await _saveToPrefs();
  }

  /// Kiểm tra và kích hoạt thông báo thật khi có giao dịch chi tiêu mới
  Future<void> checkBudgetAlertOnNewTransaction(
    TransactionModel newTx,
    List<TransactionModel> allTransactions,
  ) async {
    // Chỉ kiểm tra khi là Chi tiêu (isIncome == false)
    if (newTx.isIncome) return;

    final formatCurrency = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

    // Tìm các ngân sách tương ứng với danh mục chi tiêu này
    final matchingBudgets = budgetsNotifier.value
        .where((b) => b.category == newTx.category)
        .toList();

    for (var budget in matchingBudgets) {
      // Tính tổng số tiền đã tiêu trước giao dịch này
      final existingSpent = allTransactions
          .where((t) =>
              !t.isIncome &&
              t.category == budget.category &&
              t.id != newTx.id)
          .fold(0.0, (sum, t) => sum + t.amount);

      final totalSpent = existingSpent + newTx.amount;
      final categoryName = _getCategoryName(budget.category);
      final percent = (totalSpent / budget.limitAmount * 100).toInt();

      if (totalSpent > budget.limitAmount) {
        // Trường hợp 1: Vượt quá 100% ngân sách
        await NotificationStore().addNotification(
          title: "🚨 VƯỢT NGÂN SÁCH: $categoryName",
          content: "Khoản chi ${formatCurrency.format(newTx.amount)} cho \"${newTx.title}\" đã khiến chi tiêu $categoryName đạt ${formatCurrency.format(totalSpent)}, vượt hạn mức ${formatCurrency.format(budget.limitAmount)} ($percent%)!",
          icon: Icons.warning_rounded,
          showSystemNotification: true,
          notificationId: ('budget_over_${budget.id}').hashCode.abs(),
        );
      } else if (totalSpent >= budget.limitAmount * (budget.warningPercent / 100)) {
        // Trường hợp 2: Chạm hoặc vượt ngưỡng cảnh báo (ví dụ 80%)
        await NotificationStore().addNotification(
          title: "⚠️ CẢNH BÁO CHI TIÊU: $categoryName đạt $percent%",
          content: "Chi tiêu $categoryName đã tiêu ${formatCurrency.format(totalSpent)} / ${formatCurrency.format(budget.limitAmount)} (Ngưỡng cảnh báo: ${budget.warningPercent}%). Bạn nên cân đối chi tiêu!",
          icon: Icons.pie_chart_outline,
          showSystemNotification: true,
          notificationId: ('budget_warn_${budget.id}').hashCode.abs(),
        );
      }
    }
  }

  Future<void> _saveToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final maps = budgetsNotifier.value.map((e) => e.toMap()).toList();
      await prefs.setString(_storageKey, jsonEncode(maps));
      await CloudSyncService().saveUserDoc('budgets', {'items': maps});
    } catch (e) {
      debugPrint('Error saving budgets: $e');
    }
  }
}
