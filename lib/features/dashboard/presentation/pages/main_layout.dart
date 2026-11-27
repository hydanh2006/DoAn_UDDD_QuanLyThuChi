import 'dart:io';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/services/cloud_sync_service.dart';
import '../../../../core/services/theme_service.dart';
import '../../../../core/services/user_session_service.dart';
import 'dashboard_page.dart';
import 'package:doan_appqlthuchi/features/admin/presentation/pages/admin_panel_page.dart';

import 'package:doan_appqlthuchi/features/dashboard/presentation/pages/transactions_page.dart';
import 'package:doan_appqlthuchi/features/dashboard/presentation/pages/budget_page.dart';
import 'package:doan_appqlthuchi/features/dashboard/presentation/pages/savings_page.dart';
import 'package:doan_appqlthuchi/features/dashboard/presentation/pages/analytics_page.dart';
import 'package:doan_appqlthuchi/features/dashboard/presentation/pages/wallets_page.dart';
import 'package:doan_appqlthuchi/features/dashboard/presentation/pages/split_bill_page.dart';
import 'package:doan_appqlthuchi/features/reminder/presentation/pages/reminder_page.dart';
import 'package:doan_appqlthuchi/features/profile/presentation/pages/profile_page.dart';
import 'package:doan_appqlthuchi/features/notifications/presentation/pages/notifications_page.dart';
import 'package:doan_appqlthuchi/features/notifications/data/notification_store.dart';
import 'package:doan_appqlthuchi/features/notifications/data/notification_model.dart';

class MainLayout extends StatefulWidget {
  const MainLayout({Key? key}) : super(key: key);

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _selectedIndex = 0;

  List<Widget> get _screens => [
    DashboardPage(
      onNavigate: (index) {
        _onMenuTapped(index);
      },
    ),
    const SavingsPage(),
    const ReminderPage(),
    const NotificationsPage(),
    const ProfilePage(),
    const TransactionsPage(),
    const BudgetPage(),
    const AnalyticsPage(),
    const WalletsPage(),
    const SplitBillPage(),
    const AdminPanelPage(),
  ];

  void _onMenuTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      _scaffoldKey.currentState?.closeDrawer();
    }
  }

  Widget _buildMenuContent() {
    return Container(
      width: 250,
      color: AppColors.card(context),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'M',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Moni',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.txtPrimary(context),
                    ),
                  ),
                  if (UserSessionService().isAdmin) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.amber.shade700),
                      ),
                      child: Text(
                        'ADMIN',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.amber.shade800,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),

            _buildMenuItem(0, Icons.dashboard_outlined, 'Tổng quan'),
            _buildMenuItem(5, Icons.receipt_long_outlined, 'Giao dịch'),
            _buildMenuItem(7, Icons.pie_chart_outline, 'Thống kê & Biểu đồ'),
            _buildMenuItem(8, Icons.account_balance_wallet_outlined, 'Ví tiền & Tài khoản'),
            _buildMenuItem(6, Icons.track_changes, 'Ngân sách'),
            _buildMenuItem(1, Icons.savings_outlined, 'Tiết kiệm'),

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Divider(height: 1),
            ),

            _buildMenuItem(2, Icons.notifications_active_outlined, 'Nhắc nhở'),
            _buildMenuItem(9, Icons.group_outlined, 'Chia tiền nhóm'),
            _buildMenuItem(3, Icons.notifications_none_outlined, 'Thông báo'),
            _buildMenuItem(4, Icons.person_outline, 'Hồ sơ & Cài đặt'),
            if (UserSessionService().isAdmin) ...[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Divider(height: 1),
              ),
              _buildMenuItem(
                10,
                Icons.admin_panel_settings_outlined,
                'Quản trị hệ thống',
              ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem(int index, IconData icon, String title) {
    final isSelected = _selectedIndex == index;
    return InkWell(
      onTap: () => _onMenuTapped(index),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected ? AppColors.primary : AppColors.textSecondary,
              size: 24,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.txtPrimary(context),
                ),
              ),
            ),
            if (index == 3)
              ValueListenableBuilder<List<NotificationModel>>(
                valueListenable: NotificationStore().notificationsNotifier,
                builder: (context, notifs, _) {
                  final unreadCount = notifs.where((n) => !n.isRead).length;
                  if (unreadCount == 0) return const SizedBox.shrink();
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$unreadCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 800;

    return ValueListenableBuilder<String?>(
      valueListenable: ThemeService().backgroundImageNotifier,
      builder: (context, bgPath, _) {
        final hasBg = AppImageHelper.isValidImage(bgPath);

        final scaffold = Scaffold(
          backgroundColor: hasBg ? Colors.transparent : AppColors.bg(context),
          appBar: isDesktop
              ? null
              : AppBar(
                  backgroundColor: AppColors.card(context),
                  elevation: 0,
                  iconTheme: IconThemeData(color: AppColors.txtPrimary(context)),
                  title: Text(
                    'Moni',
                    style: TextStyle(
                      color: AppColors.txtPrimary(context),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  actions: [
                    IconButton(
                      icon: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const Icon(Icons.notifications_none_outlined),
                          ValueListenableBuilder<List<NotificationModel>>(
                            valueListenable:
                                NotificationStore().notificationsNotifier,
                            builder: (context, notifs, _) {
                              final unreadCount =
                                  notifs.where((n) => !n.isRead).length;
                              if (unreadCount == 0) {
                                return const SizedBox.shrink();
                              }
                              return Positioned(
                                right: -2,
                                top: -2,
                                child: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                  constraints: const BoxConstraints(
                                    minWidth: 16,
                                    minHeight: 16,
                                  ),
                                  child: Text(
                                    unreadCount > 9 ? '9+' : '$unreadCount',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      onPressed: () => _onMenuTapped(3),
                    ),
                  ],
                ),
          drawer: isDesktop ? null : Drawer(child: _buildMenuContent()),
          body: Row(
            children: [
              if (isDesktop)
                Row(
                  children: [
                    _buildMenuContent(),
                    const VerticalDivider(
                      width: 1,
                      thickness: 1,
                      color: Colors.black12,
                    ),
                  ],
                ),
              Expanded(child: _screens[_selectedIndex]),
            ],
          ),
        );

        if (!hasBg) return scaffold;

        return Stack(
          fit: StackFit.expand,
          children: [
            AppImageHelper.buildImage(
              bgPath,
              fit: BoxFit.cover,
            ),
            Container(
              color: (AppColors.isDark(context) ? Colors.black : Colors.white)
                  .withValues(alpha: 0.45),
            ),
            scaffold,
          ],
        );
      },
    );
  }
}
