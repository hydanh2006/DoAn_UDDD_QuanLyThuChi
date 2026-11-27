import 'package:flutter/material.dart';
import 'package:doan_appqlthuchi/core/theme/app_colors.dart';
import 'package:doan_appqlthuchi/features/reminder/data/models/reminder_model.dart';
import 'package:doan_appqlthuchi/features/reminder/data/services/reminder_service.dart';
import 'package:doan_appqlthuchi/features/reminder/presentation/widgets/add_reminder_dialog.dart';
import 'package:doan_appqlthuchi/features/reminder/presentation/widgets/reminder_item.dart';

class ReminderPage extends StatefulWidget {
  const ReminderPage({Key? key}) : super(key: key);

  @override
  State<ReminderPage> createState() => _ReminderPageState();
}

class _ReminderPageState extends State<ReminderPage> {
  String _selectedTab = 'Tất cả';
  final ReminderService _reminderService = ReminderService();

  @override
  void initState() {
    super.initState();
    _reminderService.loadReminders();
  }

  void _openAddReminderDialog([ReminderModel? editItem]) async {
    final result = await showDialog<ReminderModel>(
      context: context,
      builder: (context) => AddReminderDialog(reminderToEdit: editItem),
    );

    if (result != null) {
      await _reminderService.saveReminder(result);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              editItem != null
                  ? 'Đã cập nhật lịch nhắc & đặt lại thông báo.'
                  : 'Đã lưu lịch nhắc & kích hoạt thông báo hẹn giờ.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _confirmDelete(String id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text(
          'Bạn chắc chắn muốn xóa nhắc nhở này?',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        content: const Text('Lịch nhắc và thông báo hẹn giờ sẽ bị hủy khỏi thiết bị.'),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy', style: TextStyle(color: Colors.black)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await _reminderService.deleteReminder(id);
            },
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
  }

  void _markAsPaid(String id) async {
    await _reminderService.markAsPaid(id);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle_outline, color: Colors.black87),
              SizedBox(width: 8),
              Text(
                'Đã ghi nhận thanh toán & hủy lịch nhắc.',
                style: TextStyle(color: Colors.black87),
              ),
            ],
          ),
          backgroundColor: Colors.white,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          width: 320,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBg(context),
      body: ValueListenableBuilder<List<ReminderModel>>(
        valueListenable: _reminderService.remindersNotifier,
        builder: (context, reminders, _) {
          List<ReminderModel> list;
          if (_selectedTab == 'Chờ tới hạn') {
            list = reminders.where((r) => r.status == ReminderStatus.pending).toList();
          } else if (_selectedTab == 'Đã thanh toán') {
            list = reminders.where((r) => r.status == ReminderStatus.paid).toList();
          } else if (_selectedTab == 'Quá hạn') {
            list = reminders.where((r) => r.status == ReminderStatus.overdue).toList();
          } else {
            list = reminders;
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(32),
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
                            'Nhắc nhở',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Các hóa đơn định kỳ sắp tới và ngày đến hạn.',
                            style: TextStyle(
                              fontSize: 16,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                      ),
                      onPressed: () => _openAddReminderDialog(),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Đặt lịch nhắc'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Tabs
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['Tất cả', 'Chờ tới hạn', 'Đã thanh toán', 'Quá hạn']
                        .map((tab) {
                          final isSelected = _selectedTab == tab;
                          return Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: InkWell(
                              onTap: () => setState(() => _selectedTab = tab),
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.primary.withValues(alpha: 0.1)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  tab,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          );
                        })
                        .toList(),
                  ),
                ),
                const SizedBox(height: 24),

                // Danh sách
                if (reminders.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 64),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.inbox_outlined,
                          size: 48,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Bạn chưa có nhắc nhở nào.',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Hãy đặt lịch cho hóa đơn định kỳ để nhận thông báo.',
                          style: TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => _openAddReminderDialog(),
                          child: const Text('Đặt lịch nhắc'),
                        ),
                      ],
                    ),
                  )
                else if (list.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: const Center(
                      child: Text(
                        'Không có nhắc nhở nào trong mục này.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: list.length,
                    itemBuilder: (context, index) {
                      final reminder = list[index];
                      return ReminderItem(
                        reminder: reminder,
                        onEdit: () => _openAddReminderDialog(reminder),
                        onDelete: () => _confirmDelete(reminder.id),
                        onMarkAsPaid: () => _markAsPaid(reminder.id),
                      );
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
