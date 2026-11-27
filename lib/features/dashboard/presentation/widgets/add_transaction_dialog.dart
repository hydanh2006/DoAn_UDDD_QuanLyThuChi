import 'dart:io';
import 'package:flutter/material.dart';
import 'package:doan_appqlthuchi/core/theme/app_colors.dart';
import 'package:doan_appqlthuchi/core/services/category_service.dart';
import 'package:doan_appqlthuchi/core/services/cloud_sync_service.dart';
import 'package:doan_appqlthuchi/features/dashboard/data/models/transaction_model.dart';
import 'package:doan_appqlthuchi/features/dashboard/data/models/wallet_model.dart';
import 'package:doan_appqlthuchi/features/dashboard/data/services/wallet_service.dart';
import 'package:doan_appqlthuchi/core/services/bill_scanner_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class AddTransactionDialog extends StatefulWidget {
  final TransactionModel?
  transactionToEdit; // Nếu có dữ liệu nghĩa là đang Sửa, ngược lại là Thêm mới

  const AddTransactionDialog({Key? key, this.transactionToEdit})
    : super(key: key);

  @override
  State<AddTransactionDialog> createState() => _AddTransactionDialogState();
}

class _AddTransactionDialogState extends State<AddTransactionDialog> {
  late bool isExpenseSelected;
  late TextEditingController _titleController;
  late TextEditingController _amountController;
  late DateTime selectedDate;
  late CategoryType selectedCategory;
  List<CategoryItem> _userCategories = [];
  CategoryItem? _selectedCustomCategory;
  List<WalletModel> _userWallets = [];
  WalletModel? _selectedWallet;
  String selectedPayment = 'Tiền mặt';
  String? _attachedImagePath; // Ảnh đính kèm giao dịch

  @override
  void initState() {
    super.initState();
    if (widget.transactionToEdit != null) {
      final tx = widget.transactionToEdit!;
      isExpenseSelected = !tx.isIncome;
      _titleController = TextEditingController(text: tx.title);
      _amountController = TextEditingController(
        text: tx.amount.toStringAsFixed(0),
      );
      selectedDate = tx.date;
      selectedCategory = tx.category;
      _attachedImagePath = tx.imagePath;
    } else {
      isExpenseSelected = true;
      _titleController = TextEditingController();
      _amountController = TextEditingController();
      selectedDate = DateTime.now();
      selectedCategory = CategoryType.Food;
    }
    _loadUserCategories();
    _loadUserWallets();
  }

  Future<void> _loadUserWallets() async {
    if (WalletService().wallets.isEmpty) {
      await WalletService().loadWallets();
    }
    final wallets = WalletService().wallets;
    if (!mounted) return;
    setState(() {
      _userWallets = wallets;
      if (wallets.isNotEmpty) {
        final editWalletId = widget.transactionToEdit?.walletId;
        if (editWalletId != null) {
          _selectedWallet = wallets.firstWhere(
            (w) => w.id == editWalletId,
            orElse: () => wallets.first,
          );
        } else {
          _selectedWallet = wallets.first;
        }
      }
    });
  }

  Future<void> _loadUserCategories() async {
    final cats = await CategoryService().loadCategories();
    if (!mounted) return;
    setState(() {
      _userCategories = cats;
      if (widget.transactionToEdit != null) {
        final tx = widget.transactionToEdit!;
        final targetName = tx.categoryDisplayName.toLowerCase();
        _selectedCustomCategory = cats.firstWhere(
          (c) => c.name.toLowerCase() == targetName,
          orElse: () => _filteredCategories.isNotEmpty
              ? _filteredCategories.first
              : cats.first,
        );
      } else {
        final filtered = _filteredCategories;
        if (filtered.isNotEmpty) {
          _selectedCustomCategory = filtered.first;
          selectedCategory =
              CategoryService().mapToCategoryType(_selectedCustomCategory!.name);
        }
      }
    });
  }

  List<CategoryItem> get _filteredCategories {
    final targetType = isExpenseSelected ? 'Chi phí' : 'Thu nhập';
    final matched =
        _userCategories.where((c) => c.type == targetType).toList();
    return matched.isNotEmpty ? matched : _userCategories;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickCustomDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  bool _isScanning = false;

  void _scanBill() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt, color: AppColors.primary),
              title: const Text('Chụp ảnh hóa đơn từ Camera'),
              onTap: () {
                Navigator.pop(ctx);
                _processScan(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: AppColors.primary),
              title: const Text('Chọn ảnh hóa đơn từ Thư viện'),
              onTap: () {
                Navigator.pop(ctx);
                _processScan(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _processScan(ImageSource source) async {
    if (!mounted) return;
    setState(() => _isScanning = true);
    try {
      final result = await BillScannerService().scanBill(source);
      if (!mounted) return;
      setState(() => _isScanning = false);

      if (result != null) {
        setState(() {
          _titleController.text = result.title;
          if (result.amount > 0) {
            _amountController.text = result.amount.toStringAsFixed(0);
          }
          selectedDate = result.date;
          selectedCategory = result.category;
          isExpenseSelected = true;
          _attachedImagePath = result.imagePath;
        });

        if (mounted) {
          final formatCurrency =
              NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Đã quét xong: ${result.title} (${formatCurrency.format(result.amount)})',
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isScanning = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi khi quét hóa đơn: $e')),
        );
      }
    }
  }

  /// Chọn ảnh đính kèm cho giao dịch (hóa đơn, biên lai, ảnh minh họa)
  Future<void> _pickAttachImage() async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt, color: AppColors.primary),
              title: const Text('Chụp ảnh từ Camera'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImageFromSource(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: AppColors.primary),
              title: const Text('Chọn ảnh từ Thư viện'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImageFromSource(ImageSource.gallery);
              },
            ),
            if (_attachedImagePath != null)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
                title: const Text('Xóa ảnh đính kèm'),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _attachedImagePath = null);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImageFromSource(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: source,
        maxWidth: 640,
        maxHeight: 640,
        imageQuality: 60,
      );
      if (image == null) return;

      // Lưu ảnh vào thư mục lưu trữ cố định và mã hóa Base64 nhẹ để đồng bộ
      final appDir = await getApplicationDocumentsDirectory();
      final imgDir = Directory('${appDir.path}/transaction_images');
      if (!await imgDir.exists()) {
        await imgDir.create(recursive: true);
      }
      final fileName = 'tx_${DateTime.now().millisecondsSinceEpoch}${p.extension(image.path)}';
      final savedFile = await File(image.path).copy('${imgDir.path}/$fileName');
      final syncedImage = await AppImageHelper.fileToSyncedString(savedFile);

      if (mounted) {
        setState(() => _attachedImagePath = syncedImage);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi khi chọn ảnh: $e')),
        );
      }
    }
  }

  final List<CategoryType> categories = [
    CategoryType.Food,
    CategoryType.Rent,
    CategoryType.Shopping,
    CategoryType.Salary,
    CategoryType.Entertainment,
    CategoryType.Other,
  ];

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

  final List<String> payments = [
    'Tiền mặt',
    'Thẻ ngân hàng',
    'Ví MoMo',
    'Chuyển khoản',
  ];

  @override
  Widget build(BuildContext context) {
    final formattedInputDate = DateFormat('dd/MM/yyyy').format(selectedDate);
    final isEditing = widget.transactionToEdit != null;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      child: Container(
        width: 650.0,
        constraints: const BoxConstraints(maxHeight: 700),
        padding: const EdgeInsets.all(24.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isEditing
                        ? 'Chỉnh sửa giao dịch'
                        : (isExpenseSelected
                              ? 'Thêm chi phí'
                              : 'Thêm thu nhập'),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Nút Quét hóa đơn tự động bằng Camera / OCR
              if (!isEditing) ...[
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isScanning ? null : _scanBill,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side:
                          const BorderSide(color: AppColors.primary, width: 1.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 16,
                      ),
                    ),
                    icon: _isScanning
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.document_scanner, size: 20),
                    label: Text(
                      _isScanning
                          ? 'Đang phân tích hóa đơn...'
                          : 'Quét hóa đơn tự động (Camera / Thư viện ảnh)',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Loại Thu / Chi
              Row(
                children: [
                  Expanded(
                    child: _buildTypeCard(
                      title: 'Thu nhập',
                      isSelected: !isExpenseSelected,
                      onTap: () => setState(() {
                        isExpenseSelected = false;
                        final filtered = _filteredCategories;
                        if (filtered.isNotEmpty &&
                            (_selectedCustomCategory == null ||
                                !filtered.contains(_selectedCustomCategory))) {
                          _selectedCustomCategory = filtered.first;
                        }
                      }),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildTypeCard(
                      title: 'Chi phí',
                      isSelected: isExpenseSelected,
                      onTap: () => setState(() {
                        isExpenseSelected = true;
                        final filtered = _filteredCategories;
                        if (filtered.isNotEmpty &&
                            (_selectedCustomCategory == null ||
                                !filtered.contains(_selectedCustomCategory))) {
                          _selectedCustomCategory = filtered.first;
                        }
                      }),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Ngày giao dịch
              const Text(
                'Ngày giao dịch',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => _pickCustomDate(context),
                child: AbsorbPointer(
                  child: TextField(
                    controller: TextEditingController(text: formattedInputDate),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.calendar_today, size: 18),
                      suffixIcon: const Icon(Icons.arrow_drop_down),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Tiêu đề
              const Text(
                'Tiêu đề',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _titleController,
                decoration: InputDecoration(
                  hintText: 'Ví dụ: Cơm tấm, Lương tháng 10',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Số tiền
              const Text(
                'Số tiền',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  hintText: '0',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Danh mục (đồng bộ với danh mục cá nhân của tài khoản)
              const Text(
                'Danh mục',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _filteredCategories.isNotEmpty
                    ? _filteredCategories.map((catItem) {
                        final isSelected =
                            _selectedCustomCategory?.name == catItem.name;
                        return ChoiceChip(
                          avatar: Icon(
                            catItem.icon,
                            size: 16,
                            color: isSelected ? Colors.white : catItem.color,
                          ),
                          label: Text(catItem.name),
                          selected: isSelected,
                          selectedColor: catItem.color,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : AppColors.txtPrimary(context),
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                          onSelected: (_) {
                            setState(() {
                              _selectedCustomCategory = catItem;
                              selectedCategory = CategoryService()
                                  .mapToCategoryType(catItem.name);
                            });
                          },
                        );
                      }).toList()
                    : categories.map((catModel) {
                        final isSelected = selectedCategory == catModel;
                        final tempTransaction = TransactionModel(
                          id: '',
                          title: '',
                          amount: 0,
                          isIncome: false,
                          category: catModel,
                          date: DateTime.now(),
                        );

                        return ChoiceChip(
                          avatar: Icon(
                            tempTransaction.categoryIcon,
                            size: 16,
                            color: isSelected
                                ? Colors.white
                                : tempTransaction.categoryColor,
                          ),
                          label: Text(_getCategoryName(catModel)),
                          selected: isSelected,
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : AppColors.txtPrimary(context),
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                          onSelected: (selected) {
                            setState(() => selectedCategory = catModel);
                          },
                        );
                      }).toList(),
              ),
              const SizedBox(height: 24),

              // Ảnh đính kèm giao dịch
              const Text(
                'Ảnh đính kèm',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickAttachImage,
                child: AppImageHelper.isValidImage(_attachedImagePath)
                    ? Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: AppImageHelper.buildImage(
                              _attachedImagePath,
                              width: double.infinity,
                              height: 160,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: GestureDetector(
                              onTap: () => setState(() => _attachedImagePath = null),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    : Container(
                        width: double.infinity,
                        height: 100,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.grey.shade300,
                            style: BorderStyle.solid,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 32,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Thêm hình ảnh hóa đơn / biên lai',
                              style: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
              const SizedBox(height: 24),
              // Ví thanh toán (liên kết trừ/cộng trực tiếp số dư ví)
              const Text(
                'Ví / Tài khoản thanh toán',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _userWallets.isNotEmpty
                    ? _userWallets.map((wallet) {
                        final isSelected = _selectedWallet?.id == wallet.id;
                        final walletColor = Color(wallet.colorValue);
                        IconData walletIcon = Icons.account_balance_wallet;
                        if (wallet.type == 'Ngân hàng') {
                          walletIcon = Icons.account_balance;
                        } else if (wallet.type == 'Ví điện tử') {
                          walletIcon = Icons.phone_android;
                        }
                        return ChoiceChip(
                          avatar: Icon(
                            walletIcon,
                            size: 16,
                            color: isSelected ? Colors.white : walletColor,
                          ),
                          label: Text(wallet.name),
                          selected: isSelected,
                          selectedColor: walletColor,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : AppColors.txtPrimary(context),
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                          onSelected: (_) {
                            setState(() => _selectedWallet = wallet);
                          },
                        );
                      }).toList()
                    : payments.map((method) {
                        final isSelected = selectedPayment == method;
                        return ChoiceChip(
                          avatar: Icon(
                            Icons.payment,
                            size: 16,
                            color: isSelected ? Colors.white : AppColors.primary,
                          ),
                          label: Text(method),
                          selected: isSelected,
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : AppColors.txtPrimary(context),
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                          onSelected: (selected) {
                            setState(() => selectedPayment = method);
                          },
                        );
                      }).toList(),
              ),
              const SizedBox(height: 24),
              // Nút Lưu / Cập nhật
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () {
                        final titleText = _titleController.text.trim();
                        final amountValue =
                            double.tryParse(_amountController.text.trim()) ??
                            0.0;

                        final transactionId = isEditing
                            ? widget.transactionToEdit!.id
                            : DateTime.now().millisecondsSinceEpoch.toString();

                        final resultTransaction = TransactionModel(
                          id: transactionId,
                          title: titleText.isEmpty ? 'Giao dịch' : titleText,
                          amount: amountValue,
                          isIncome: !isExpenseSelected,
                          category: _selectedCustomCategory != null
                              ? CategoryService()
                                  .mapToCategoryType(_selectedCustomCategory!.name)
                              : selectedCategory,
                          date: selectedDate,
                          imagePath: _attachedImagePath,
                          customCategoryName: _selectedCustomCategory?.name,
                          customCategoryIconCode:
                              _selectedCustomCategory?.icon.codePoint,
                          customCategoryColorValue:
                              _selectedCustomCategory?.color.toARGB32(),
                          walletId: _selectedWallet?.id,
                          walletName: _selectedWallet?.name,
                        );

                        Navigator.of(context).pop(resultTransaction);
                      },
                      child: Text(
                        isEditing ? 'CẬP NHẬT GIAO DỊCH' : 'THÊM GIAO DỊCH',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 1,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text(
                        'Hủy',
                        style: TextStyle(color: AppColors.textPrimary),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypeCard({
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.1)
              : Colors.white,
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: isSelected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
