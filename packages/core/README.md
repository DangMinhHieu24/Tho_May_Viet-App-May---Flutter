# Core Package

Package chứa các tài nguyên dùng chung cho toàn bộ ứng dụng.

## Nội dung

### Theme
- `app_colors.dart`: Material Design 3 color palette
- `app_theme.dart`: Theme configuration
- `app_text_styles.dart`: Typography system

## Sử dụng

```dart
import 'package:core/core.dart';

// Sử dụng colors
Container(
  color: AppColors.primary,
)

// Sử dụng text styles
Text(
  'Hello',
  style: AppTextStyles.titleLarge,
)
```

## Mở rộng

Có thể thêm:
- Constants
- Utils
- Shared widgets
- Extensions
- Validators
