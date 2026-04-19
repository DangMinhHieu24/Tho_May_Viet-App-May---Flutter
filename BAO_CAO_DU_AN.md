# BÁO CÁO DỰ ÁN ỨNG DỤNG QUẢN LÝ MAY MẶC - MH STUDIO

## 1. TỔNG QUAN DỰ ÁN

### 1.1. Thông tin cơ bản
- **Tên ứng dụng**: MH Studio
- **Nền tảng**: Android (Flutter)
- **Phiên bản**: 1.0.0
- **Ngôn ngữ lập trình**: Dart (Flutter Framework)
- **Kiến trúc**: Clean Architecture với BLoC Pattern
- **Mục đích**: Ứng dụng quản lý thông tin khách hàng và số đo cho cửa hàng may mặc

### 1.2. Mục tiêu dự án
Xây dựng ứng dụng di động giúp chủ cửa hàng may mặc:
- Quản lý thông tin khách hàng (tên, số điện thoại, ảnh đại diện)
- Lưu trữ số đo cơ thể của khách hàng
- Theo dõi lịch sử số đo qua các lần đo
- Đặt lịch nhắc nhở cho các công việc liên quan đến khách hàng
- Tính toán vải cần thiết dựa trên số đo

---

## 2. KIẾN TRÚC HỆ THỐNG

### 2.1. Cấu trúc thư mục
```
lua_dao_app/
├── lib/
│   └── main.dart                    # Entry point
├── packages/
│   ├── core/                        # Core utilities, themes, errors
│   │   ├── lib/
│   │   │   ├── theme/              # App colors, text styles, theme
│   │   │   ├── error/              # Failure classes
│   │   │   └── usecase/            # Base usecase interface
│   │   └── pubspec.yaml
│   └── home/                        # Main feature package
│       ├── lib/
│       │   ├── data/               # Data layer
│       │   │   ├── datasources/    # Local data sources (Hive)
│       │   │   ├── models/         # Data models
│       │   │   └── repositories/   # Repository implementations
│       │   ├── domain/             # Domain layer
│       │   │   ├── entities/       # Business entities
│       │   │   ├── repositories/   # Repository interfaces
│       │   │   └── usecases/       # Business logic
│       │   ├── presentation/       # Presentation layer
│       │   │   ├── bloc/           # BLoC state management
│       │   │   ├── pages/          # UI screens
│       │   │   └── widgets/        # Reusable widgets
│       │   └── di/                 # Dependency injection
│       └── pubspec.yaml
├── android/                         # Android native code
├── ios/                            # iOS native code
└── assets/                         # Images, fonts, icons
```

### 2.2. Kiến trúc Clean Architecture

#### Domain Layer (Lớp nghiệp vụ)
- **Entities**: Customer, Measurement
- **Repositories**: Interfaces cho CustomerRepository, MeasurementRepository
- **Usecases**: GetRecentCustomers, AddMeasurement

#### Data Layer (Lớp dữ liệu)
- **Data Sources**: CustomerLocalDataSource, MeasurementLocalDataSource
- **Models**: CustomerModel, MeasurementModel (với Hive adapters)
- **Repositories**: Implementations của repository interfaces

#### Presentation Layer (Lớp giao diện)
- **BLoC**: HomeBloc quản lý state của trang chủ
- **Pages**: HomePage, AddCustomerPage, CustomerDetailPage, ReminderPage, ProfilePage
- **Widgets**: Các component UI tái sử dụng

---

## 3. CHỨC NĂNG CHI TIẾT

### 3.1. Quản lý khách hàng

#### 3.1.1. Thêm khách hàng mới
- Nhập thông tin: Tên (bắt buộc), Số điện thoại (tùy chọn)
- Chụp/chọn ảnh đại diện từ thư viện
- Nhập số đo cơ thể (10 chỉ số):
  - Dài áo, Dài quần
  - Ngực, Hạ đáy
  - Vòng tùng, Vòng mông
  - Thun, Gối
  - Vòng eo, Ống
- Ghi chú thêm thông tin
- Lưu vào database local (Hive)

#### 3.1.2. Xem danh sách khách hàng
- Hiển thị danh sách khách hàng gần đây
- Tìm kiếm khách hàng theo tên
- Xem thông tin tóm tắt: Ảnh, tên, số đo gần nhất

#### 3.1.3. Chi tiết khách hàng
- Xem đầy đủ thông tin khách hàng
- Xem lịch sử số đo (tất cả các lần đo)
- Chỉnh sửa thông tin cơ bản
- Thêm số đo mới
- Tính toán vải cần thiết
- Xóa khách hàng

### 3.2. Quản lý số đo

#### 3.2.1. Các chỉ số đo
1. **Dài áo** (cm): Chiều dài áo từ vai đến gấu
2. **Dài quần** (cm): Chiều dài quần từ eo đến gấu
3. **Ngực** (cm): Vòng ngực
4. **Hạ đáy** (cm): Khoảng cách từ eo đến đáy
5. **Vòng tùng** (cm): Vòng tùng váy/áo
6. **Vòng mông** (cm): Vòng mông
7. **Thun** (cm): Độ co giãn thun
8. **Gối** (cm): Vòng gối
9. **Vòng eo** (cm): Vòng eo
10. **Ống** (cm): Vòng ống quần

#### 3.2.2. Tính năng
- Lưu trữ nhiều lần đo cho mỗi khách hàng
- Hiển thị số đo mới nhất
- So sánh số đo giữa các lần
- Validation: Chỉ chấp nhận số dương

### 3.3. Nhắc nhở

#### 3.3.1. Tạo nhắc nhở
- Chọn ngày nhắc (Date Picker)
- Chọn giờ nhắc (Custom Time Picker với scroll wheel)
- Chọn buổi (Sáng/Chiều)
- Chọn mức độ ưu tiên:
  - Nhắc nhở may đo
  - Giao hàng
  - Khác (tùy chỉnh)
- Nhập nội dung nhắc nhở

#### 3.3.2. Quản lý nhắc nhở
- Xem danh sách nhắc nhở đã đặt
- Hiển thị trạng thái (Đã qua/Sắp tới)
- Xóa nhắc nhở
- Nhận thông báo đúng giờ (Flutter Local Notifications)

#### 3.3.3. Hệ thống thông báo
- Sử dụng `flutter_local_notifications` plugin
- Hỗ trợ Android notification channels
- Lưu trữ nhắc nhở trong Hive database
- Timezone support với `flutter_timezone`

### 3.4. Tính toán vải

#### 3.4.1. Công thức tính
- **Vải áo**: (Dài áo + 10) × 1.5 mét
- **Vải quần**: (Dài quần + 15) × 1.5 mét

#### 3.4.2. Hiển thị
- Tự động tính khi có số đo
- Hiển thị kết quả theo mét
- Làm tròn 1 chữ số thập phân

### 3.5. Hồ sơ người dùng
- Xem/chỉnh sửa tên hiển thị
- Chọn ảnh đại diện
- Thông tin liên hệ
- Cài đặt ứng dụng

---

## 4. CÔNG NGHỆ SỬ DỤNG

### 4.1. Framework & Language
- **Flutter**: 3.x (Cross-platform framework)
- **Dart**: 3.x (Programming language)

### 4.2. State Management
- **flutter_bloc**: 8.1.6 - BLoC pattern implementation
- **bloc**: 8.1.4 - Core BLoC library

### 4.3. Local Storage
- **hive**: 2.2.3 - NoSQL database
- **hive_flutter**: 1.1.0 - Hive integration for Flutter
- **hive_generator**: 2.0.1 - Code generation for Hive

### 4.4. Dependency Injection
- **get_it**: 7.7.0 - Service locator

### 4.5. Functional Programming
- **dartz**: 0.10.1 - Functional programming (Either, Option)

### 4.6. Image Handling
- **image_picker**: 1.1.2 - Pick images from gallery/camera
- **crop_your_image**: 1.1.0 - Image cropping

### 4.7. Notifications
- **flutter_local_notifications**: 17.2.4 - Local notifications
- **flutter_timezone**: 4.1.1 - Timezone support
- **timezone**: 0.9.4 - Timezone data

### 4.8. UI/UX
- **Custom theme** với màu chủ đạo hồng (#B01F64)
- **Material Design 3** components
- **Custom fonts**: Roboto
- **Gradient backgrounds** và shadows

---

## 5. CƠ SỞ DỮ LIỆU

### 5.1. Hive Database Structure

#### 5.1.1. Customer Box
```dart
@HiveType(typeId: 0)
class CustomerModel {
  @HiveField(0) String id;
  @HiveField(1) String name;
  @HiveField(2) String? phoneNumber;
  @HiveField(3) String? avatarUrl;  // Base64 encoded image
  @HiveField(4) String? note;
  @HiveField(5) DateTime lastVisit;
}
```

#### 5.1.2. Measurement Box
```dart
@HiveType(typeId: 1)
class MeasurementModel {
  @HiveField(0) String id;
  @HiveField(1) String customerId;
  @HiveField(2) double bust;        // Ngực
  @HiveField(3) double waist;       // Vòng eo
  @HiveField(4) double hips;        // Vòng mông
  @HiveField(5) double? skirtRound; // Vòng tùng
  @HiveField(6) double hipDrop;     // Hạ đáy
  @HiveField(7) double? knee;       // Gối
  @HiveField(8) double? legOpening; // Ống
  @HiveField(9) double? shirtLength;// Dài áo
  @HiveField(10) double? pantsLength;// Dài quần
  @HiveField(11) double? elastic;   // Thun
  @HiveField(12) DateTime createdAt;
}
```

#### 5.1.3. Reminder Box
```dart
Map<int, dynamic> {
  'id': int,
  'title': String,
  'body': String,
  'priority': String,
  'scheduledAt': String (ISO8601),
}
```

### 5.2. Data Flow
1. **Write**: UI → BLoC → UseCase → Repository → DataSource → Hive
2. **Read**: Hive → DataSource → Repository → UseCase → BLoC → UI

---

## 6. GIAO DIỆN NGƯỜI DÙNG

### 6.1. Màu sắc chủ đạo
- **Primary**: #B01F64 (Hồng đậm)
- **Secondary**: #6D4EA2 (Tím)
- **Background**: #FFF5F9 (Hồng nhạt)
- **Surface**: #FFFCFE (Trắng kem)
- **Error**: #8B0E45 (Đỏ đậm)

### 6.2. Typography
- **Font family**: Roboto
- **Display Large**: 57px, Bold
- **Headline Large**: 32px, Bold
- **Title Large**: 22px, Bold
- **Body Medium**: 14px, Regular
- **Label Small**: 11px, Bold

### 6.3. Các màn hình chính

#### 6.3.1. Trang chủ (HomePage)
- App bar với avatar và notification bell
- Banner khuyến mãi
- Section nhập số đo nhanh
- Danh sách khách hàng gần đây
- Bottom navigation bar

#### 6.3.2. Thêm khách hàng (AddCustomerPage)
- Form nhập thông tin
- Avatar picker
- Grid 10 ô nhập số đo
- Nút "Tạo khách hàng"

#### 6.3.3. Chi tiết khách hàng (CustomerDetailPage)
- Thông tin khách hàng
- Lịch sử số đo
- Tính toán vải
- Nút chỉnh sửa/xóa

#### 6.3.4. Nhắc nhở (ReminderPage)
- Form tạo nhắc nhở
- Custom time picker
- Danh sách nhắc nhở
- Trạng thái đã qua/sắp tới

#### 6.3.5. Hồ sơ (ProfilePage)
- Thông tin cá nhân
- Cài đặt

---

## 7. XỬ LÝ LỖI & VALIDATION

### 7.1. Validation Rules
- **Tên khách hàng**: Bắt buộc, không được rỗng
- **Số điện thoại**: Tùy chọn, format số
- **Số đo**: Phải là số dương, cho phép thập phân
- **Thời gian nhắc nhở**: Phải lớn hơn thời điểm hiện tại

### 7.2. Error Handling
- Sử dụng `Either<Failure, Success>` từ dartz
- Các loại Failure:
  - `ServerFailure`: Lỗi server (không dùng trong app này)
  - `CacheFailure`: Lỗi local storage
  - `ValidationFailure`: Lỗi validation

### 7.3. User Feedback
- SnackBar cho thông báo ngắn
- Dialog cho xác nhận quan trọng
- Loading indicators khi xử lý
- Error messages rõ ràng bằng tiếng Việt

---

## 8. BẢO MẬT & QUYỀN RIÊNG TƯ

### 8.1. Quyền ứng dụng (Android)
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM"/>
<uses-permission android:name="android.permission.USE_EXACT_ALARM"/>
<uses-permission android:name="android.permission.WAKE_LOCK"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
```

### 8.2. Lưu trữ dữ liệu
- Tất cả dữ liệu lưu local trên thiết bị
- Không có server backend
- Ảnh được encode base64 và lưu trong database
- Không thu thập dữ liệu người dùng

---

## 9. TESTING & DEBUGGING

### 9.1. Debug Logging
- Sử dụng `debugPrint()` cho logging
- Log các sự kiện quan trọng:
  - Customer CRUD operations
  - Measurement save/load
  - Notification scheduling
  - Navigation events

### 9.2. Error Tracking
- Try-catch blocks cho async operations
- Mounted checks trước khi setState
- Null safety với Dart 3

---

## 10. BUILD & DEPLOYMENT

### 10.1. Build Commands
```bash
# Clean project
flutter clean

# Get dependencies
flutter pub get

# Build debug APK
flutter build apk --debug

# Build release APK
flutter build apk --release

# Run on device
flutter run
```

### 10.2. Build Configuration
- **minSdkVersion**: 21 (Android 5.0)
- **targetSdkVersion**: 34 (Android 14)
- **compileSdkVersion**: 34

### 10.3. ProGuard Rules
```proguard
# Flutter Local Notifications
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keep class androidx.core.app.NotificationCompat** { *; }
-keep class androidx.work.** { *; }

# Hive
-keep class hive.** { *; }
-keep @hive.HiveType class * { *; }
```

---

## 11. HƯỚNG PHÁT TRIỂN TƯƠNG LAI

### 11.1. Tính năng mới
1. **Đồng bộ cloud**: Backup dữ liệu lên Firebase
2. **In hóa đơn**: Tạo và in hóa đơn cho khách hàng
3. **Quản lý đơn hàng**: Theo dõi trạng thái đơn hàng
4. **Thống kê**: Báo cáo doanh thu, khách hàng
5. **Multi-language**: Hỗ trợ tiếng Anh
6. **Dark mode**: Chế độ tối

### 11.2. Cải thiện hiệu năng
1. Lazy loading cho danh sách khách hàng
2. Image caching và compression
3. Database indexing
4. Pagination cho lịch sử số đo

### 11.3. UX Improvements
1. Onboarding tutorial
2. Quick actions
3. Gesture controls
4. Voice input cho số đo

---

## 12. VẤN ĐỀ ĐÃ GIẢI QUYẾT

### 12.1. UI Issues
- ✅ Fix time picker number overlap trên các thiết bị khác nhau
- ✅ Fix measurement input layout (2 rows thay vì 3 columns)
- ✅ Fix customer detail page overflow
- ✅ Add expired reminder styling

### 12.2. Functionality Issues
- ✅ Fix notification system crashes
- ✅ Fix delete customer functionality
- ✅ Remove required measurement validation
- ✅ Fix notification permissions on Android 12+
- ✅ Fix ProGuard issues in release build

### 12.3. Performance Issues
- ✅ Add debug logging for troubleshooting
- ✅ Fix widget disposal issues
- ✅ Handle context.read errors gracefully

---

## 13. KẾT LUẬN

### 13.1. Điểm mạnh
- ✅ Kiến trúc Clean Architecture dễ bảo trì
- ✅ UI/UX đẹp, thân thiện với người dùng Việt Nam
- ✅ Offline-first, không cần internet
- ✅ Nhanh, mượt mà
- ✅ Dữ liệu được bảo mật local

### 13.2. Điểm cần cải thiện
- ⚠️ Chưa có backup cloud
- ⚠️ Chưa có tính năng in ấn
- ⚠️ Chưa có thống kê chi tiết
- ⚠️ Chưa hỗ trợ nhiều ngôn ngữ

### 13.3. Đánh giá chung
Ứng dụng MH Studio là một giải pháp quản lý khách hàng và số đo hiệu quả cho các cửa hàng may mặc nhỏ và vừa. Với kiến trúc rõ ràng, code dễ bảo trì và UI/UX thân thiện, ứng dụng đáp ứng tốt nhu cầu cơ bản của người dùng.

---

## PHỤ LỤC

### A. Cấu trúc Dependencies
```yaml
dependencies:
  flutter:
    sdk: flutter
  
  # State Management
  flutter_bloc: ^8.1.6
  bloc: ^8.1.4
  
  # Local Storage
  hive: ^2.2.3
  hive_flutter: ^1.1.0
  
  # Dependency Injection
  get_it: ^7.7.0
  
  # Functional Programming
  dartz: ^0.10.1
  
  # Image
  image_picker: ^1.1.2
  crop_your_image: ^1.1.0
  
  # Notifications
  flutter_local_notifications: ^17.2.4
  flutter_timezone: ^4.1.1
  timezone: ^0.9.4
  
  # Core package
  core:
    path: packages/core
  
  # Home package
  home:
    path: packages/home

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^2.0.0
  hive_generator: ^2.0.1
  build_runner: ^2.4.12
  flutter_launcher_icons: ^0.14.2
```

### B. Liên hệ & Hỗ trợ
- **Developer**: [Tên developer]
- **Email**: [Email]
- **GitHub**: https://github.com/DangMinhHieu24/Tho_May_Viet-App-May---Flutter.git
- **Version**: 1.0.0
- **Last Updated**: April 2026

---

*Tài liệu này được tạo tự động và có thể được cập nhật theo thời gian.*
