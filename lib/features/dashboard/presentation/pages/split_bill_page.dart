import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:doan_appqlthuchi/core/theme/app_colors.dart';

class MemberItem {
  final String name;
  bool isPaid;

  MemberItem({required this.name, this.isPaid = false});
}

class SplitBillPage extends StatefulWidget {
  const SplitBillPage({Key? key}) : super(key: key);

  @override
  State<SplitBillPage> createState() => _SplitBillPageState();
}

class _SplitBillPageState extends State<SplitBillPage> {
  final TextEditingController _titleController =
      TextEditingController(text: 'Tiền ăn uống');
  final TextEditingController _amountController =
      TextEditingController(text: '600000');
  final TextEditingController _memberController = TextEditingController();

  final List<MemberItem> _members = [
    MemberItem(name: 'Tôi (Người trả)', isPaid: true),
    MemberItem(name: 'Minh', isPaid: false),
    MemberItem(name: 'Hoàng', isPaid: false),
  ];

  double get _totalAmount => double.tryParse(_amountController.text) ?? 0.0;

  double get _amountPerPerson {
    if (_members.isEmpty) return 0.0;
    return _totalAmount / _members.length;
  }

  void _addMember() {
    final name = _memberController.text.trim();
    if (name.isNotEmpty) {
      setState(() {
        _members.add(MemberItem(name: name, isPaid: false));
        _memberController.clear();
      });
    }
  }

  void _shareSummary() {
    final formatCurrency = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
    final StringBuffer buffer = StringBuffer();

    buffer.writeln('🧾 HÓA ĐƠN CHIA TIỀN: ${_titleController.text.trim()}');
    buffer.writeln('💰 Tổng cộng: ${formatCurrency.format(_totalAmount)}');
    buffer.writeln(
        '👥 Số người: ${_members.length} -> Mỗi người: ${formatCurrency.format(_amountPerPerson)}');
    buffer.writeln('------------------------------');
    buffer.writeln('Danh sách đóng tiền:');
    for (var m in _members) {
      buffer.writeln('- ${m.name}: ${m.isPaid ? "Đã trả ✅" : "Chưa trả ⏳"}');
    }
    buffer.writeln('------------------------------');
    buffer.writeln('Vui lòng chuyển khoản lại giúp mình nhé!');

    SharePlus.instance.share(
      ShareParams(
        text: buffer.toString(),
        subject: 'Chia tiền hóa đơn: ${_titleController.text}',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formatCurrency = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg(context),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Chia tiền nhóm (Split Bill)',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: AppColors.txtPrimary(context),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Chia đều hóa đơn ăn uống, tiền phòng trọ và theo dõi thu tiền.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _shareSummary,
                    icon: const Icon(Icons.share, size: 18),
                    label: const Text('Gửi tin nhắn chia tiền'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Nhập thông tin hóa đơn
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.card(context),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Mục đích / Tên sự kiện',
                      hintText: 'Ví dụ: Ăn lẩu Haidilao, Tiền điện...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Tổng số tiền cần chia (VNĐ)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Thẻ Kết quả chia tiền
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'MỖI NGƯỜI CẦN TRẢ:',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        formatCurrency.format(_amountPerPerson),
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_members.length} người',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Danh sách thành viên tham gia
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Danh sách thành viên',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Đã đóng: ${_members.where((m) => m.isPaid).length} / ${_members.length}',
                  style: const TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Ô thêm thành viên
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _memberController,
                    onSubmitted: (_) => _addMember(),
                    decoration: const InputDecoration(
                      hintText: 'Nhập tên thành viên (ví dụ: Lan, Dũng...)',
                      border: OutlineInputBorder(),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: _addMember,
                  icon: const Icon(Icons.person_add, size: 18),
                  label: const Text('Thêm'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 16),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Danh sách thẻ thành viên
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _members.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final member = _members[index];
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: member.isPaid
                            ? Colors.green.withValues(alpha: 0.1)
                            : Colors.grey.shade100,
                        child: Icon(
                          member.isPaid ? Icons.check : Icons.person,
                          color: member.isPaid ? Colors.green : Colors.grey,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          member.name,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: member.isPaid
                                ? Colors.black87
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            member.isPaid = !member.isPaid;
                          });
                        },
                        icon: Icon(
                          member.isPaid
                              ? Icons.check_box
                              : Icons.check_box_outline_blank,
                          color: member.isPaid ? Colors.green : Colors.grey,
                        ),
                        label: Text(
                          member.isPaid ? 'Đã đóng' : 'Chưa đóng',
                          style: TextStyle(
                            color: member.isPaid ? Colors.green : Colors.grey,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close,
                            size: 18, color: Colors.grey),
                        onPressed: () {
                          setState(() {
                            _members.removeAt(index);
                          });
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
