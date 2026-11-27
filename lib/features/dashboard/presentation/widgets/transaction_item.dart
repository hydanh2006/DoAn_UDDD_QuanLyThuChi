
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/services/cloud_sync_service.dart';

import 'package:intl/intl.dart';
class TransactionItem extends StatelessWidget {
  final String title;
  final String time;
  final double amount;
  final bool isIncome;
  final IconData icon;
  final Color iconBackgroundColor;
  final String? imagePath;

  const TransactionItem({
    Key? key,
    required this.title,
    required this.time,
    required this.amount,
    required this.isIncome,
    required this.icon,
    required this.iconBackgroundColor,
    this.imagePath,
  }) : super(key: key);

  void _showFullImage(BuildContext context) {
    if (imagePath == null) return;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AppImageHelper.buildImage(
                imagePath,
                fit: BoxFit.contain,
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: GestureDetector(
                onTap: () => Navigator.pop(ctx),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, color: Colors.white, size: 20),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Format số tiền (ví dụ: 50.000 đ)
    final formatCurrency = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
    final bool hasImage = AppImageHelper.isValidImage(imagePath);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Khối chứa Icon
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconBackgroundColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  // Tự động đổi màu icon: Xanh nếu là thu nhập, Đỏ nếu là chi phí
                  color: isIncome ? AppColors.income : AppColors.expense,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),

              // Khối Tiêu đề & Thời gian
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.txtPrimary(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Text(
                          time,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if (hasImage) ...[
                          const SizedBox(width: 6),
                          const Icon(Icons.image, size: 14, color: Colors.grey),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              // Khối hiển thị Số tiền
              Text(
                isIncome
                    ? '+ ${formatCurrency.format(amount)}'
                    : formatCurrency.format(amount),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  // Màu tiền: Xanh nếu thu nhập, Đen/Trắng theo theme nếu chi phí
                  color: isIncome ? AppColors.income : AppColors.txtPrimary(context),
                ),
              ),
            ],
          ),

          // Hiển thị ảnh đính kèm dạng thumbnail
          if (hasImage) ...[
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => _showFullImage(context),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AppImageHelper.buildImage(
                  imagePath,
                  width: double.infinity,
                  height: 140,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
