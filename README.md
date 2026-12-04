# 💰 Moni — Ứng Dụng Quản Lý Thu Chi Cá Nhân (`doan_appqlthuchi`)

> **Moni** là ứng dụng quản lý tài chính cá nhân đa nền tảng được phát triển bằng **Flutter** kết hợp **Cloud Firestore**, giúp người dùng theo dõi thu chi theo thời gian thực, quản lý đa ví, thiết lập ngân sách cảnh báo thông minh, quét hóa đơn tự động (OCR), lập mục tiêu tiết kiệm, chia tiền nhóm và xuất báo cáo PDF/CSV.

---

## 📖 Mục lục

- [Mô tả dự án](#-mô-tả-dự-án)
- [Công nghệ sử dụng](#-công-nghệ-sử-dụng)
- [Các tính năng chính](#-các-tính-năng-chính)
- [Cấu trúc thư mục & file dự án](#-cấu-trúc-thư-mục--file-dự-án)
- [Cấu trúc cơ sở dữ liệu (Firestore & Local Storage)](#-cấu-trúc-cơ-sở-dữ-liệu)
- [Hướng dẫn cài đặt & khởi chạy](#-hướng-dẫn-cài-đặt--khởi-chạy)
- [Tài khoản kiểm thử](#-tài-khoản-kiểm-thử)

---

## 📝 Mô tả dự án

Trong cuộc sống hàng ngày, việc ghi chép thủ công các khoản thu chi dễ gây sai sót và khó kiểm soát dòng tiền tổng thể. **Moni** được xây dựng nhằm giải quyết bài toán quản lý tài chính cá nhân một cách trực quan, nhanh chóng và đồng bộ trên nhiều thiết bị:

- **Đồng bộ đám mây (Cloud Sync) & Ngoại tuyến (Offline Cache):** Dữ liệu giao dịch được cập nhật theo thời gian thực trên **Cloud Firestore**, đồng thời các cấu hình ví, ngân sách, danh mục, nhắc nhở và hồ sơ được cache cục bộ qua **SharedPreferences** theo từng tài khoản riêng biệt.
- **Tự động hóa thao tác nhập liệu:** Tích hợp **Google ML Kit Text Recognition** hỗ trợ chụp/chọn ảnh hóa đơn để tự động bóc tách tên cửa hàng, ngày giao dịch, tổng tiền và phân loại danh mục.
- **Hỗ trợ đa nền tảng & Giao diện thích ứng (Responsive UI):** Hoạt động trên Android, Windows và Web; tự động chuyển đổi bố cục Drawer (Mobile) và Sidebar cố định (Desktop `>= 800px`), hỗ trợ **Light/Dark Mode** và hình nền tùy chỉnh.

---

## 🛠 Công nghệ sử dụng

| Nhóm công nghệ | Thư viện / Dịch vụ | Phiên bản (`pubspec.yaml`) | Vai trò trong dự án |
| :--- | :--- | :--- | :--- |
| **Framework & Ngôn ngữ** | Flutter / Dart | Dart SDK `^3.13.1` | Xây dựng giao diện và logic ứng dụng đa nền tảng |
| **Backend & Cloud DB** | `firebase_core`, `cloud_firestore`, `firebase_auth` | `^5.2.0` / `^7.2.0` / `^7.1.0` | Kết nối Firebase (`doan-appqlthuchi`), lưu trữ và đồng bộ dữ liệu thời gian thực |
| **Lưu trữ cục bộ** | `shared_preferences`, `path_provider` | `^2.5.6` / `^2.1.6` | Lưu phiên đăng nhập, bộ nhớ đệm dữ liệu theo user và lưu tệp ảnh/báo cáo |
| **Quét hóa đơn (OCR)** | `google_mlkit_text_recognition`, `image_picker` | `^1.0.3` / `^1.2.4` | Chụp/chọn ảnh hóa đơn và nhận diện văn bản tiếng Việt/Latin tự động |
| **Biểu đồ & Thống kê** | `fl_chart` | `^1.3.1` | Vẽ biểu đồ tròn (`PieChart`) cơ cấu chi tiêu và biểu đồ cột (`BarChart`) Thu - Chi |
| **Thông báo cục bộ** | `flutter_local_notifications`, `timezone` | `^23.0.4` / `^0.11.2` | Gửi thông báo tức thời và lên lịch nhắc nhở hóa đơn đến hạn theo múi giờ |
| **Xuất báo cáo & Chia sẻ** | `pdf`, `share_plus` | `^3.13.1` / `^13.3.1` | Xuất báo cáo tài chính ra PDF/CSV (UTF-8 BOM) và chia sẻ hóa đơn nhóm |
| **Định dạng dữ liệu** | `intl` | `^0.20.3` | Định dạng tiền tệ Việt Nam (`vi_VN`, `đ`) và ngày giờ |

---

## ✨ Các tính năng chính

### 1. Xác thực & Quản lý phiên (`auth`)
- Đăng nhập, đăng ký tài khoản mới (kiểm tra ràng buộc mật khẩu thời gian thực: tối thiểu 8 ký tự, có chữ số hoặc ký tự đặc biệt, khác tên đăng nhập), đổi mật khẩu và màn hình hỗ trợ quên mật khẩu.
- Cô lập hoàn toàn dữ liệu cục bộ và dữ liệu Cloud theo từng `username`.
- Kiểm tra trạng thái khóa tài khoản từ Admin trước khi cho phép đăng nhập.

### 2. Tổng quan (`DashboardPage`)
- Hiển thị **Số dư hiện tại**, **Tổng thu nhập**, **Tổng chi phí** tính trực tiếp từ luồng giao dịch thời gian thực.
- Hiển thị danh sách giao dịch gần đây và nút thao tác nhanh chuyển tới các phân hệ.

### 3. Quản lý giao dịch & Quét hóa đơn OCR (`TransactionsPage`, `BillScannerService`)
- Thêm, sửa, xóa giao dịch thu/chi; tìm kiếm theo tiêu đề và lọc theo loại (*Tất cả / Thu nhập / Chi phí*).
- Liên kết giao dịch với **Ví thanh toán**: tự động cộng/trừ hoặc hoàn tác số dư ví khi thêm, sửa, xóa giao dịch.
- Đính kèm ảnh biên lai/hóa đơn (hỗ trợ nén mã hóa Base64 để đồng bộ qua Firestore).
- **Quét hóa đơn thông minh (OCR):** Tự động nhận diện tên cửa hàng, ngày lập hóa đơn, tổng số tiền cần thanh toán và gợi ý danh mục dựa trên từ khóa.
- **Xuất báo cáo (`ExportService`):** Xuất danh sách giao dịch ra tệp **CSV** (hỗ trợ mở trực tiếp bằng Excel với tiếng Việt có dấu nhờ UTF-8 BOM) hoặc **PDF** kèm bảng tổng hợp Thu/Chi/Số dư.

### 4. Thống kê & Biểu đồ (`AnalyticsPage`)
- Lọc dữ liệu theo **Tuần này** (7 ngày gần nhất), **Tháng này**, hoặc **Tất cả**.
- Tính toán **Tỷ lệ tiết kiệm ròng**, vẽ biểu đồ tròn (**PieChart**) tỷ trọng chi tiêu theo danh mục và biểu đồ cột (**BarChart**) đối chiếu Thu nhập vs Chi phí.

### 5. Quản lý Ví tiền & Tài khoản (`WalletsPage`)
- Quản lý nhiều nguồn tiền theo loại (*Tiền mặt*, *Ngân hàng*, *Ví điện tử*).
- Khởi tạo sẵn 3 ví mặc định (*Tiền mặt*, *Tài khoản MB Bank*, *Ví MoMo*), hỗ trợ thêm/sửa/xóa ví và **chuyển tiền nội bộ giữa các ví**.

### 6. Ngân sách & Cảnh báo chi tiêu (`BudgetPage`, `BudgetService`)
- Thiết lập hạn mức chi tiêu theo từng danh mục và chu kỳ (mặc định ngưỡng cảnh báo `80%`).
- Tự động kiểm tra tổng chi mỗi khi phát sinh giao dịch mới: gửi thông báo vào hộp thư ứng dụng và thông báo đẩy hệ thống khi chạm ngưỡng cảnh báo hoặc vượt `100%` hạn mức.

### 7. Mục tiêu Tiết kiệm (`SavingsPage`)
- Tạo các hũ/mục tiêu tiết kiệm với số tiền mục tiêu, chu kỳ, ngày kết thúc và ảnh bìa tùy chọn.
- Nạp tiền vào mục tiêu và theo dõi lịch sử từng lần gửi cùng phần trăm tiến độ hoàn thành.

### 8. Nhắc nhở thanh toán hóa đơn (`ReminderPage`, `ReminderService`)
- Tạo lịch nhắc cho các khoản định kỳ hoặc một lần (*Tiền điện*, *Tiền nước*, *Internet*, *Học phí*, *Bảo hiểm*, *Trả góp xe*,...).
- Tự động cập nhật trạng thái quá hạn (`overdue`), cho phép đánh dấu **Đã thanh toán** (`paid`) và tự động lên lịch thông báo hệ thống qua `flutter_local_notifications`.

### 9. Chia tiền nhóm (`SplitBillPage`)
- Nhập tên sự kiện, tổng số tiền và danh sách thành viên để tự động chia đều số tiền mỗi người.
- Đánh dấu trạng thái **Đã trả / Chưa trả** cho từng thành viên và chia sẻ bảng tổng kết qua `share_plus`.

### 10. Hộp thư Thông báo, Hồ sơ & Giao diện (`NotificationsPage`, `ProfilePage`)
- Nhận và quản lý thông báo hệ thống (cảnh báo ngân sách, nhắc nhở hóa đơn, thông báo phát từ Admin) kèm bộ đếm chưa đọc trên thanh điều hướng.
- Tùy chỉnh thông tin hồ sơ, ảnh đại diện, quản lý danh mục Thu/Chi cá nhân (tên, biểu tượng, màu sắc).
- Chuyển đổi **Chế độ Sáng / Tối (Dark Mode)** và cài đặt **ảnh nền ứng dụng** đồng bộ lên Cloud.

### 11. Quản trị hệ thống (`AdminPanelPage`)
- Dành riêng cho tài khoản `admin`: xem tổng số tài khoản Cloud, tổng số giao dịch và tổng dòng tiền toàn hệ thống.
- Xem chi tiết giao dịch của từng tài khoản, đặt lại mật khẩu người dùng, khóa/mở khóa tài khoản, xóa tài khoản và **phát thông báo toàn hệ thống** (`system/broadcast`).

---

## 📁 Cấu trúc thư mục & file dự án

```text
doan_appqlthuchi/
├── android/                                  # Cấu hình build Android & google-services.json
├── web/                                      # Cấu hình chạy Flutter Web
├── windows/                                  # Cấu hình build ứng dụng Windows (CMake/C++)
├── test/                                     # Thư mục kiểm thử (unit/widget tests)
├── firebase.json                             # Cấu hình Firebase project (doan-appqlthuchi)
├── pubspec.yaml                              # Khai báo dependencies & metadata dự án
├── analysis_options.yaml                     # Quy tắc lint của Flutter
├── README.md                                 # Tài liệu dự án
└── lib/
    ├── main.dart                             # Điểm khởi chạy ứng dụng, khởi tạo Firebase & các Service
    ├── firebase_options.dart                 # Cấu hình Firebase tự động cho Android/Web/Windows
    ├── core/
    │   ├── services/
    │   │   ├── bill_scanner_service.dart     # Nhận diện & bóc tách thông tin hóa đơn bằng ML Kit OCR
    │   │   ├── category_service.dart         # Quản lý danh mục Thu/Chi cá nhân & đồng bộ Cloud
    │   │   ├── cloud_sync_service.dart       # Đồng bộ Firestore (users, app_data, admin, broadcast) & AppImageHelper
    │   │   ├── export_service.dart           # Xuất báo cáo tài chính định dạng CSV và PDF
    │   │   ├── notification_service.dart     # Khởi tạo và lập lịch thông báo cục bộ hệ thống
    │   │   ├── theme_service.dart            # Quản lý Light/Dark Mode và hình nền tùy chỉnh
    │   │   └── user_session_service.dart     # Quản lý phiên đăng nhập, xác thực & cô lập khóa theo user
    │   └── theme/
    │       └── app_colors.dart               # Bảng màu chủ đạo và màu thích ứng theo Light/Dark theme
    └── features/
        ├── admin/
        │   └── presentation/pages/
        │       └── admin_panel_page.dart     # Trang quản trị hệ thống dành cho Admin
        ├── auth/
        │   └── presentation/pages/
        │       ├── login_page.dart           # Màn hình đăng nhập
        │       ├── register_page.dart        # Màn hình đăng ký tài khoản
        │       └── forgot_password_page.dart # Màn hình hỗ trợ quên mật khẩu
        ├── dashboard/
        │   ├── data/
        │   │   ├── mock_data.dart            # Dữ liệu mẫu tham khảo
        │   │   ├── models/
        │   │   │   ├── budget_model.dart     # Model ngân sách (BudgetModel)
        │   │   │   ├── transaction_model.dart# Model giao dịch (TransactionModel, CategoryType)
        │   │   │   └── wallet_model.dart     # Model ví thanh toán (WalletModel)
        │   │   └── services/
        │   │       ├── budget_service.dart   # CRUD ngân sách & kiểm tra cảnh báo vượt hạn mức
        │   │       ├── transaction_service.dart # CRUD giao dịch Firestore Realtime & cập nhật số dư ví
        │   │       └── wallet_service.dart   # CRUD ví tiền, chuyển tiền giữa các ví & điều chỉnh số dư
        │   └── presentation/
        │       ├── pages/
        │       │   ├── main_layout.dart      # Khung điều hướng chính (Sidebar Desktop / Drawer Mobile)
        │       │   ├── dashboard_page.dart   # Màn hình Tổng quan tài chính
        │       │   ├── transactions_page.dart# Màn hình Danh sách giao dịch, lọc, tìm kiếm & xuất file
        │       │   ├── analytics_page.dart   # Màn hình Thống kê & Biểu đồ (PieChart, BarChart)
        │       │   ├── wallets_page.dart     # Màn hình Quản lý ví tiền & Chuyển tiền
        │       │   ├── budget_page.dart      # Màn hình Quản lý ngân sách chi tiêu
        │       │   ├── savings_page.dart     # Màn hình Mục tiêu tiết kiệm & Lịch sử nạp tiền
        │       │   └── split_bill_page.dart  # Màn hình Chia tiền nhóm
        │       └── widgets/
        │           ├── add_budget_dialog.dart      # Hộp thoại thêm/sửa ngân sách
        │           ├── add_goal_dialog.dart        # Hộp thoại thêm mục tiêu tiết kiệm
        │           ├── add_transaction_dialog.dart # Hộp thoại thêm/sửa giao dịch & quét hóa đơn OCR
        │           ├── balance_card.dart           # Widget thẻ hiển thị số dư
        │           ├── deposit_dialog.dart         # Hộp thoại nạp tiền vào mục tiêu tiết kiệm
        │           └── transaction_item.dart       # Widget hiển thị một dòng giao dịch
        ├── notifications/
        │   ├── data/
        │   │   ├── notification_model.dart   # Model thông báo
        │   │   └── notification_store.dart   # Quản lý hộp thư thông báo & đồng bộ Admin broadcast
        │   └── presentation/pages/
        │       └── notifications_page.dart   # Màn hình Hộp thư thông báo
        ├── profile/
        │   └── presentation/pages/
        │       └── profile_page.dart         # Màn hình Hồ sơ cá nhân, Danh mục & Cài đặt giao diện
        └── reminder/
            ├── data/
            │   ├── models/
            │   │   └── reminder_model.dart   # Model nhắc nhở hóa đơn (ReminderStatus: pending/paid/overdue)
            │   └── services/
            │       └── reminder_service.dart # Quản lý nhắc nhở, kiểm tra quá hạn & đặt lịch thông báo
            └── presentation/
                ├── pages/
                │   └── reminder_page.dart    # Màn hình Quản lý nhắc nhở hóa đơn
                └── widgets/
                    ├── add_reminder_dialog.dart # Hộp thoại tạo nhắc nhở mới
                    └── reminder_item.dart       # Widget hiển thị thẻ nhắc nhở
```

---

## 🗄 Cấu trúc cơ sở dữ liệu

Ứng dụng sử dụng mô hình lưu trữ kết hợp giữa **Cloud Firestore** (đồng bộ đa thiết bị) và **SharedPreferences** (bộ nhớ đệm cục bộ & trạng thái phiên).

### 1. Cloud Firestore (`FirebaseFirestore`)

```text
firestore_root/
├── users/
│   └── {username}/                           # Document tài khoản người dùng
│       ├── username: string
│       ├── password: string
│       ├── isLocked: bool                    # Trạng thái bị Admin khóa hay không
│       ├── updatedAt: timestamp
│       │
│       ├── transactions/                     # Subcollection lưu từng giao dịch (Realtime Stream)
│       │   └── {transactionId}/
│       │       ├── title: string
│       │       ├── amount: double
│       │       ├── isIncome: bool            # true = Thu nhập, false = Chi phí
│       │       ├── category: string          # Food | Rent | Shopping | Salary | Entertainment | Other
│       │       ├── date: int                 # millisecondsSinceEpoch
│       │       ├── imagePath: string?        # Base64 data URI hoặc đường dẫn ảnh hóa đơn
│       │       ├── customCategoryName: string?
│       │       ├── customCategoryIconCode: int?
│       │       ├── customCategoryColorValue: int?
│       │       ├── walletId: string?
│       │       └── walletName: string?
│       │
│       └── app_data/                         # Subcollection lưu dữ liệu cấu hình & module của user
│           ├── wallets                       # { items: List<WalletModel>, updatedAt }
│           ├── budgets                       # { items: List<BudgetModel>, updatedAt }
│           ├── reminders                     # { items: List<ReminderModel>, updatedAt }
│           ├── categories                    # { items: List<CategoryItem>, updatedAt }
│           ├── goals                         # { items: List<SavingGoalModel>, updatedAt }
│           ├── profile                       # { name, email, phone, currency, avatar, updatedAt }
│           └── appearance                    # { bgImage: string?, updatedAt }
│
└── system/
    └── broadcast                             # Document thông báo toàn hệ thống do Admin phát
        ├── id: string
        ├── title: string
        ├── content: string
        ├── sender: string                    # "admin"
        └── createdAt: timestamp
```

<details>
<summary><strong>Chi tiết các cấu trúc con trong <code>app_data</code></strong></summary>

- **`WalletModel`** (`app_data/wallets.items`): `id`, `name`, `balance`, `type` (`Tiền mặt` | `Ngân hàng` | `Ví điện tử`), `colorValue`.
- **`BudgetModel`** (`app_data/budgets.items`): `id`, `category`, `limitAmount`, `period`, `startDate` (epoch ms), `endDate` (epoch ms), `warningPercent`.
- **`ReminderModel`** (`app_data/reminders.items`): `id`, `title`, `amount`, `frequency`, `reminderDate` (epoch ms), `dueDate` (epoch ms), `note`, `status` (`pending` | `paid` | `overdue`).
- **`CategoryItem`** (`app_data/categories.items`): `name`, `type` (`Thu nhập` | `Chi phí`), `iconCode`, `colorValue`.
- **`SavingGoalModel`** (`app_data/goals.items`): `id`, `title`, `targetAmount`, `period`, `endDate` (epoch ms), `currentAmount`, `imagePath`, `history` (`[{ amount, date, note }]`).

</details>

### 2. Lưu trữ cục bộ (`SharedPreferences`)

Dữ liệu cục bộ được phân tách theo từng tài khoản bằng hậu tố `_<username>` (tạo qua `UserSessionService.userKey`):

- **Phiên & Tài khoản (Global):** `current_user`, `is_logged_in`, `accounts_map`, `app_is_dark_mode`.
- **Theo từng tài khoản:** `app_wallets_list_<user>`, `app_budgets_list_<user>`, `app_reminders_list_<user>`, `app_categories_<user>`, `app_goals_<user>`, `app_notifications_list_<user>`, `last_broadcast_id_<user>`, `app_bg_image_<user>`, `profile_name_<user>`, `profile_email_<user>`, `profile_phone_<user>`, `profile_currency_<user>`, `profile_avatar_<user>`.

---

## 🚀 Hướng dẫn cài đặt & khởi chạy

### Yêu cầu môi trường
- **Flutter SDK** (hỗ trợ Dart SDK `^3.13.1`)
- **Android Studio** / **VS Code** kèm Flutter & Dart extensions
- Thiết bị Android thật hoặc Android Emulator (khuyến nghị dùng thiết bị/emulator Android để trải nghiệm đầy đủ tính năng **Quét hóa đơn ML Kit OCR** và **Thông báo cục bộ**), hoặc chạy trên **Windows / Chrome**.
- Kết nối Internet để đồng bộ dữ liệu với **Firebase Cloud Firestore**.

### Các bước cài đặt

1. **Clone repository về máy:**
   ```bash
   git clone https://github.com/hydanh2006/DoAn_UDDD_QuanLyThuChi.git
   cd DoAn_UDDD_QuanLyThuChi
   ```
   *(Lưu ý: nếu mã nguồn Flutter nằm trong thư mục con `doan_appqlthuchi`, hãy di chuyển vào thư mục chứa file `pubspec.yaml` trước khi chạy lệnh bên dưới.)*

2. **Cài đặt các thư viện phụ thuộc:**
   ```bash
   flutter pub get
   ```

3. **Kiểm tra cấu hình môi trường Flutter:**
   ```bash
   flutter doctor
   ```

4. **Khởi chạy ứng dụng:**
   - Chạy trên thiết bị Android đang kết nối hoặc Emulator:
     ```bash
     flutter run
     ```
   - Chạy trên Windows Desktop:
     ```bash
     flutter run -d windows
     ```
   - Chạy trên trình duyệt Web (Chrome):
     ```bash
     flutter run -d chrome
     ```

5. *(Tùy chọn)* **Build file cài đặt APK cho Android:**
   ```bash
   flutter build apk --release
   ```

---

## 🔐 Tài khoản kiểm thử

### 1. Tài khoản Quản trị viên (Admin) — Khởi tạo sẵn
Tài khoản mặc định được tích hợp sẵn trong `UserSessionService` để kiểm thử toàn bộ chức năng người dùng lẫn trang **Quản trị hệ thống**:

| Vai trò | Tên đăng nhập | Mật khẩu | Ghi chú |
| :--- | :--- | :--- | :--- |
| **Quản trị viên (`ADMIN`)** | `admin` | `123456` | Có mục **Quản trị hệ thống** trên menu, kèm dữ liệu nhắc nhở mẫu ban đầu |

### 2. Tài khoản Người dùng thường (User)
- Bạn có thể nhấn **"Đăng ký tại đây"** ngay tại màn hình Đăng nhập để tạo tài khoản mới và kiểm thử luồng dữ liệu độc lập + đồng bộ Cloud Firestore.
- **Điều kiện mật khẩu khi đăng ký:**
  - Tối thiểu **8 ký tự**.
  - Chứa ít nhất **1 chữ số hoặc ký tự đặc biệt**.
  - Không trùng với tên đăng nhập.
