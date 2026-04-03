# Home Package

Feature package cho màn hình trang chủ của ứng dụng Lụa Đào.

## Cấu trúc

```
lib/
├── presentation/
│   ├── pages/
│   │   └── home_page.dart
│   └── widgets/
│       ├── home_app_bar.dart
│       ├── recent_customers_section.dart
│       ├── measurement_input_section.dart
│       ├── result_suggestions_section.dart
│       ├── promotion_banner.dart
│       ├── bottom_nav_bar.dart
│       └── floating_action_button_custom.dart
├── domain/          # Sẽ thêm
└── data/            # Sẽ thêm
```

## Features

- Hiển thị danh sách khách hàng gần đây
- Form nhập số đo
- Hiển thị kết quả gợi ý
- Banner quảng cáo
- Navigation bar

## Dependencies

- `core`: Shared resources (theme, colors, typography)

## Sử dụng

```dart
import 'package:home/home.dart';

// Sử dụng HomePage
MaterialApp(
  home: HomePage(),
)
```
