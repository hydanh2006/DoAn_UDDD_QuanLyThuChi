import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:doan_appqlthuchi/core/theme/app_colors.dart';
import 'package:doan_appqlthuchi/core/services/category_service.dart';
import 'package:doan_appqlthuchi/core/services/cloud_sync_service.dart';
import 'package:doan_appqlthuchi/core/services/user_session_service.dart';
import 'package:doan_appqlthuchi/features/auth/presentation/pages/login_page.dart';
import 'package:doan_appqlthuchi/core/services/theme_service.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({Key? key}) : super(key: key);

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  String _displayName = "Minh Tân";
  String _email = "tankg509@gmail.com";
  String? _avatarPath;
  String _categoryFilter = 'Tất cả';

  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _currencyController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: _displayName);
    _emailController = TextEditingController(text: _email);
    _phoneController = TextEditingController();
    _currencyController = TextEditingController(text: "VND");
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _currencyController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final session = UserSessionService();
    final defaultName = session.currentUsername;

    // Nạp danh mục riêng của tài khoản qua CategoryService
    final loadedCats = await CategoryService().loadCategories();

    // Nạp thông tin hồ sơ từ Cloud (nếu có) và đồng bộ với SharedPreferences
    final cloudProfile = await CloudSyncService().loadUserDoc('profile');
    if (cloudProfile != null) {
      if (cloudProfile['name'] != null) {
        await prefs.setString(
            session.userKey('profile_name'), cloudProfile['name']);
      }
      if (cloudProfile['email'] != null) {
        await prefs.setString(
            session.userKey('profile_email'), cloudProfile['email']);
      }
      if (cloudProfile['phone'] != null) {
        await prefs.setString(
            session.userKey('profile_phone'), cloudProfile['phone']);
      }
      if (cloudProfile['currency'] != null) {
        await prefs.setString(
            session.userKey('profile_currency'), cloudProfile['currency']);
      }
      if (cloudProfile['avatar'] != null) {
        await prefs.setString(
            session.userKey('profile_avatar'), cloudProfile['avatar']);
      }
    }

    if (!mounted) return;
    setState(() {
      _displayName =
          prefs.getString(session.userKey('profile_name')) ?? defaultName;
      _email = prefs.getString(session.userKey('profile_email')) ??
          "$defaultName@moni.app";
      _avatarPath = prefs.getString(session.userKey('profile_avatar'));

      _nameController.text = _displayName;
      _emailController.text = _email;
      _phoneController.text =
          prefs.getString(session.userKey('profile_phone')) ?? "";
      _currencyController.text =
          prefs.getString(session.userKey('profile_currency')) ?? "VND";
      categories = loadedCats;
    });
  }

  Future<void> _saveCategories() async {
    await CategoryService().saveCategories(categories);
  }

  Future<void> _saveProfileInfo() async {
    final newName = _nameController.text.trim();
    final newEmail = _emailController.text.trim();
    final newPhone = _phoneController.text.trim();
    final newCurrency = _currencyController.text.trim();

    if (newName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập họ tên hiển thị!')),
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final session = UserSessionService();
    final currencyValue = newCurrency.isEmpty ? 'VND' : newCurrency;
    await prefs.setString(session.userKey('profile_name'), newName);
    await prefs.setString(session.userKey('profile_email'), newEmail);
    await prefs.setString(session.userKey('profile_phone'), newPhone);
    await prefs.setString(session.userKey('profile_currency'), currencyValue);
    await CloudSyncService().saveUserDoc('profile', {
      'name': newName,
      'email': newEmail,
      'phone': newPhone,
      'currency': currencyValue,
    });

    if (!mounted) return;
    setState(() {
      _displayName = newName;
      _email = newEmail;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã lưu thông tin cá nhân thành công!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> _pickAvatarImage() async {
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
              title: const Text('Chụp ảnh mới'),
              onTap: () {
                Navigator.pop(ctx);
                _saveAvatarFromSource(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: AppColors.primary),
              title: const Text('Chọn từ Thư viện ảnh'),
              onTap: () {
                Navigator.pop(ctx);
                _saveAvatarFromSource(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveAvatarFromSource(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: source,
        maxWidth: 400,
        maxHeight: 400,
        imageQuality: 60,
      );
      if (image == null) return;

      final appDir = await getApplicationDocumentsDirectory();
      final fileName = 'avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final savedFile = await File(image.path).copy('${appDir.path}/$fileName');
      final syncedAvatar = await AppImageHelper.fileToSyncedString(savedFile);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          UserSessionService().userKey('profile_avatar'), syncedAvatar);
      await CloudSyncService().saveUserDoc('profile', {'avatar': syncedAvatar});

      if (mounted) {
        setState(() => _avatarPath = syncedAvatar);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã cập nhật ảnh đại diện!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi khi chọn ảnh: $e')),
        );
      }
    }
  }

  List<CategoryItem> categories = [
    CategoryItem(name: 'Ăn uống', type: 'Thu nhập', icon: Icons.restaurant),
    CategoryItem(name: 'Ăn vặt', type: 'Chi phí', icon: Icons.fastfood),
    CategoryItem(
      name: 'Lương',
      type: 'Thu nhập',
      icon: Icons.account_balance_wallet,
    ),
    CategoryItem(name: 'Tiền nhà', type: 'Chi phí', icon: Icons.home),
  ];

  void _deleteCategory(int index) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text(
          'Xóa danh mục',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Bạn có chắc chắn muốn xóa danh mục "${categories[index].name}" không?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Hủy', style: TextStyle(color: Colors.grey.shade700)),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() => categories.removeAt(index));
              _saveCategories();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('Đã xóa danh mục')));
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
            ),
            child: const Text('Xóa', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showCategoryDialog({int? indexToEdit}) {
    showDialog(
      context: context,
      builder: (BuildContext context) => AddCategoryDialog(
        categoryToEdit: indexToEdit != null ? categories[indexToEdit] : null,
      ),
    ).then((result) {
      if (result != null && result is CategoryItem) {
        setState(() {
          if (indexToEdit != null) {
            categories[indexToEdit] = result;
          } else {
            categories.add(result);
          }
        });
        _saveCategories();
      }
    });
  }

  void _showLogoutConfirmDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          title: const Text(
            'Xác nhận đăng xuất',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: const Text(
            'Bạn có chắc chắn muốn đăng xuất khỏi ứng dụng không?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Hủy', style: TextStyle(color: Colors.grey.shade700)),
            ),
            ElevatedButton(
              onPressed: () async {
                await UserSessionService().logoutUser();
                if (context.mounted) {
                  Navigator.of(context).pop();
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => const LoginPage()),
                    (Route<dynamic> route) => false,
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade600,
              ),
              child: const Text(
                'Đăng xuất',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        bool isMobile = constraints.maxWidth < 800;

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: AppColors.scaffoldBg(context),
          drawer: isMobile
              ? const Drawer(child: Center(child: Text("Menu Điều Hướng")))
              : null,
          floatingActionButton: isMobile
              ? FloatingActionButton(
                  backgroundColor: AppColors.card(context),
                  elevation: 4,
                  onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                  child: Icon(Icons.menu, color: AppColors.txtPrimary(context)),
                )
              : null,
          floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
          body: SingleChildScrollView(
            padding: EdgeInsets.all(isMobile ? 16.0 : 32.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Hồ sơ & Cài đặt",
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  "Cập nhật thông tin cá nhân và quản lý danh mục chi tiêu của bạn.",
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 32),

                if (isMobile)
                  Column(
                    children: [
                      _buildProfileCard(),
                      const SizedBox(height: 16),
                      _buildAppearanceCard(),
                      const SizedBox(height: 16),
                      _buildInfoForm(),
                      const SizedBox(height: 16),
                      _buildCategoryCard(isMobile: true),
                    ],
                  )
                else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 4,
                        child: Column(
                          children: [
                            _buildProfileCard(),
                            const SizedBox(height: 24),
                            _buildAppearanceCard(),
                            const SizedBox(height: 24),
                            _buildInfoForm(),
                          ],
                        ),
                      ),
                      const SizedBox(width: 32),
                      Expanded(
                        flex: 6,
                        child: _buildCategoryCard(isMobile: false),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProfileCard() {
    final avatarProvider = AppImageHelper.imageProvider(_avatarPath);
    final bool hasAvatar = avatarProvider != null;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        border: Border.all(color: AppColors.border(context)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 35,
                backgroundColor: Colors.blue.shade50,
                backgroundImage: avatarProvider,
                child: !hasAvatar
                    ? Icon(
                        Icons.person,
                        size: 40,
                        color: Colors.blue.shade700,
                      )
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            _displayName,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: AppColors.txtPrimary(context),
                            ),
                            overflow: TextOverflow.ellipsis,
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
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.amber.shade700),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.workspace_premium,
                                  size: 13,
                                  color: Colors.amber.shade800,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  'ADMIN',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.amber.shade800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      _email,
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 14,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _pickAvatarImage,
              icon: const Icon(Icons.upload_outlined, size: 18),
              label: const Text("Đổi ảnh đại diện"),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.txtPrimary(context),
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: BorderSide(color: AppColors.border(context)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppearanceCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        border: Border.all(color: AppColors.border(context)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Cài đặt giao diện",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: AppColors.txtPrimary(context),
            ),
          ),
          const SizedBox(height: 16),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: ThemeService().themeModeNotifier,
            builder: (context, mode, _) {
              final isDark = mode == ThemeMode.dark;
              return SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(
                  isDark ? Icons.dark_mode : Icons.light_mode,
                  color: isDark ? Colors.amber : Colors.blue,
                ),
                title: Text(
                  "Chế độ giao diện Tối (Dark Mode)",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.txtPrimary(context),
                  ),
                ),
                subtitle: Text(
                  isDark
                      ? "Đang bật giao diện nền tối bảo vệ mắt"
                      : "Đang bật giao diện nền sáng",
                  style: const TextStyle(fontSize: 12),
                ),
                value: isDark,
                onChanged: (val) => ThemeService().toggleTheme(val),
              );
            },
          ),
          const Divider(height: 24),
          ValueListenableBuilder<String?>(
            valueListenable: ThemeService().backgroundImageNotifier,
            builder: (context, bgPath, _) {
              final hasBg = AppImageHelper.isValidImage(bgPath);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.wallpaper_outlined,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Hình nền chung của ứng dụng",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.txtPrimary(context),
                              ),
                            ),
                            Text(
                              hasBg
                                  ? "Đang sử dụng ảnh nền tùy chỉnh"
                                  : "Mặc định (nền đơn sắc)",
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (hasBg) ...[
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: AppImageHelper.buildImage(
                        bgPath,
                        height: 110,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickAppBackground,
                          icon: const Icon(Icons.add_photo_alternate_outlined,
                              size: 18),
                          label: Text(hasBg ? "Đổi ảnh nền" : "Chọn ảnh nền"),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: BorderSide(color: AppColors.primary),
                          ),
                        ),
                      ),
                      if (hasBg) ...[
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () async {
                            await ThemeService().setBackgroundImage(null);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Đã xóa ảnh nền ứng dụng'),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.delete_outline,
                              size: 18, color: Colors.redAccent),
                          label: const Text(
                            "Xóa",
                            style: TextStyle(color: Colors.redAccent),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.redAccent),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _pickAppBackground() async {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Chọn ảnh nền từ thư viện'),
              onTap: () {
                Navigator.pop(ctx);
                _saveAppBackgroundFromSource(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Chụp ảnh nền mới'),
              onTap: () {
                Navigator.pop(ctx);
                _saveAppBackgroundFromSource(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveAppBackgroundFromSource(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 720,
        maxHeight: 720,
        imageQuality: 60,
      );
      if (picked == null) return;

      final dir = await getApplicationDocumentsDirectory();
      final username = UserSessionService().currentUsername;
      final savedPath =
          '${dir.path}/app_bg_${username}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final savedFile = await File(picked.path).copy(savedPath);
      final syncedBg = await AppImageHelper.fileToSyncedString(savedFile);

      await ThemeService().setBackgroundImage(syncedBg);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã cập nhật hình nền chung của ứng dụng'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể chọn ảnh nền: $e')),
        );
      }
    }
  }

  Widget _buildInfoForm() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        border: Border.all(color: AppColors.border(context)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTextField(
              "Họ tên hiển thị", "Nhập họ tên", _nameController),
          const SizedBox(height: 16),
          _buildTextField("Email", "Nhập địa chỉ email", _emailController),
          const SizedBox(height: 16),
          _buildTextField(
              "Số điện thoại", "Ví dụ: 0912345678", _phoneController),
          const SizedBox(height: 16),
          _buildTextField("Đơn vị tiền tệ", "VND", _currencyController),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saveProfileInfo,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                "LƯU THAY ĐỔI",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (BuildContext context) =>
                      const ChangePasswordDialog(),
                );
              },
              child: Text(
                "Đổi mật khẩu",
                style: TextStyle(
                  color: Colors.blue.shade400,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(
      String label, String hint, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 14,
            color: AppColors.txtPrimary(context),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          style: TextStyle(color: AppColors.txtPrimary(context)),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey.shade500),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: AppColors.border(context)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: AppColors.border(context)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryCard({required bool isMobile}) {
    final filteredEntries = categories
        .asMap()
        .entries
        .where((e) =>
            _categoryFilter == 'Tất cả' || e.value.type == _categoryFilter)
        .toList();

    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        border: Border.all(color: AppColors.border(context)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Danh mục của tôi",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.txtPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "${categories.length} danh mục • Tùy chỉnh theo tài khoản",
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _showCategoryDialog(),
                icon: const Icon(Icons.add, size: 18, color: Colors.white),
                label: isMobile
                    ? const Text("Thêm", style: TextStyle(color: Colors.white))
                    : const Text(
                        "Thêm danh mục",
                        style: TextStyle(color: Colors.white),
                      ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['Tất cả', 'Chi phí', 'Thu nhập'].map((tab) {
                final isSelected = _categoryFilter == tab;
                final count = tab == 'Tất cả'
                    ? categories.length
                    : categories.where((c) => c.type == tab).length;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('$tab ($count)'),
                    selected: isSelected,
                    selectedColor: AppColors.primary.withValues(alpha: 0.15),
                    labelStyle: TextStyle(
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.txtPrimary(context),
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                      fontSize: 12,
                    ),
                    onSelected: (_) => setState(() => _categoryFilter = tab),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
          if (filteredEntries.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  "Chưa có danh mục nào trong nhóm này",
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredEntries.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final realIndex = filteredEntries[i].key;
                final cat = filteredEntries[i].value;
                final isIncome = cat.type == 'Thu nhập';
                final badgeColor =
                    isIncome ? const Color(0xFF10B981) : const Color(0xFFEF4444);

                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.bg(context),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: cat.color.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: cat.color.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(cat.icon, color: cat.color, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cat.name,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                                color: AppColors.txtPrimary(context),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: badgeColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                cat.type,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: badgeColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.edit_outlined,
                          size: 20,
                          color: Colors.grey.shade500,
                        ),
                        onPressed: () =>
                            _showCategoryDialog(indexToEdit: realIndex),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.delete_outline,
                          size: 20,
                          color: Colors.red.shade400,
                        ),
                        onPressed: () => _deleteCategory(realIndex),
                      ),
                    ],
                  ),
                );
              },
            ),
          const SizedBox(height: 24),
          SizedBox(
            width: isMobile ? double.infinity : null,
            child: OutlinedButton.icon(
              onPressed: _showLogoutConfirmDialog,
              icon: const Icon(Icons.logout, size: 18),
              label: const Text("ĐĂNG XUẤT"),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.txtPrimary(context),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                side: BorderSide(color: AppColors.border(context)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AddCategoryDialog extends StatefulWidget {
  final CategoryItem? categoryToEdit;
  const AddCategoryDialog({Key? key, this.categoryToEdit}) : super(key: key);

  @override
  State<AddCategoryDialog> createState() => _AddCategoryDialogState();
}

class _AddCategoryDialogState extends State<AddCategoryDialog> {
  late TextEditingController _nameController;
  late String _selectedType;
  late IconData _selectedIcon;
  late Color _selectedColor;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.categoryToEdit?.name ?? '',
    );
    _selectedType = widget.categoryToEdit?.type ?? 'Chi phí';
    _selectedIcon = widget.categoryToEdit?.icon ?? Icons.restaurant;
    _selectedColor = widget.categoryToEdit?.color ?? kCategoryColors.first;
  }

  @override
  Widget build(BuildContext context) {
    bool isEditing = widget.categoryToEdit != null;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 450,
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEditing ? "Sửa danh mục" : "Thêm danh mục",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.txtPrimary(context),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _nameController,
                decoration: InputDecoration(
                  hintText: "Tên danh mục",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _buildTypeChip('Thu nhập'),
                  const SizedBox(width: 8),
                  _buildTypeChip('Chi phí'),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                "Chọn màu sắc",
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.txtPrimary(context),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: kCategoryColors.map((color) {
                  final isSelected = _selectedColor.toARGB32() == color.toARGB32();
                  return GestureDetector(
                    onTap: () => setState(() => _selectedColor = color),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: isSelected
                            ? Border.all(
                                color: AppColors.txtPrimary(context),
                                width: 3,
                              )
                            : null,
                      ),
                      child: isSelected
                          ? const Icon(
                              Icons.check,
                              color: Colors.white,
                              size: 18,
                            )
                          : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Text(
                "Chọn biểu tượng",
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.txtPrimary(context),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: kCategoryIcons.map((icon) {
                  final isSelected = _selectedIcon == icon;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedIcon = icon),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? _selectedColor.withValues(alpha: 0.15)
                            : AppColors.bg(context),
                        border: Border.all(
                          color: isSelected
                              ? _selectedColor
                              : AppColors.border(context),
                          width: isSelected ? 2 : 1,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        icon,
                        color: isSelected
                            ? _selectedColor
                            : AppColors.txtPrimary(context),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      "Hủy",
                      style: TextStyle(color: AppColors.txtPrimary(context)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: () {
                      if (_nameController.text.isNotEmpty) {
                        Navigator.pop(
                          context,
                          CategoryItem(
                            name: _nameController.text,
                            type: _selectedType,
                            icon: _selectedIcon,
                            color: _selectedColor,
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                    ),
                    child: const Text(
                      "LƯU",
                      style: TextStyle(color: Colors.white),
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

  Widget _buildTypeChip(String type) {
    final isSelected = _selectedType == type;
    return GestureDetector(
      onTap: () => setState(() => _selectedType = type),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.15)
              : AppColors.bg(context),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border(context),
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          type,
          style: TextStyle(
            color: isSelected ? AppColors.primary : AppColors.txtPrimary(context),
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class ChangePasswordDialog extends StatefulWidget {
  const ChangePasswordDialog({Key? key}) : super(key: key);

  @override
  State<ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<ChangePasswordDialog> {
  final TextEditingController _currentPasswordController =
      TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 400,
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Đổi mật khẩu",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _buildPasswordField(
                label: "Mật khẩu hiện tại",
                controller: _currentPasswordController,
                isObscure: _obscureCurrent,
                onToggleVisibility: () =>
                    setState(() => _obscureCurrent = !_obscureCurrent),
              ),
              const SizedBox(height: 16),
              _buildPasswordField(
                label: "Mật khẩu mới",
                controller: _newPasswordController,
                isObscure: _obscureNew,
                onToggleVisibility: () =>
                    setState(() => _obscureNew = !_obscureNew),
              ),
              const SizedBox(height: 16),
              _buildPasswordField(
                label: "Xác nhận mật khẩu mới",
                controller: _confirmPasswordController,
                isObscure: _obscureConfirm,
                onToggleVisibility: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Đổi mật khẩu thành công!')),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade800,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    "LƯU THAY ĐỔI",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPasswordField({
    required String label,
    required TextEditingController controller,
    required bool isObscure,
    required VoidCallback onToggleVisibility,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: isObscure,
          decoration: InputDecoration(
            hintText: "Nhập $label...",
            hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            suffixIcon: IconButton(
              icon: Icon(
                isObscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: Colors.grey.shade600,
              ),
              onPressed: onToggleVisibility,
            ),
          ),
        ),
      ],
    );
  }
}
