import 'package:flutter/widgets.dart';

/// Shared dimensions and spacing for all screens.
abstract final class AppSpacing {
  static const xs = 4.0, sm = 8.0, md = 16.0, lg = 24.0, xl = 32.0, xxl = 48.0;
  static const radiusSm = 10.0, radiusMd = 14.0, radiusLg = 18.0, radiusXl = 24.0;
  static const page = EdgeInsets.fromLTRB(20, 20, 20, 28);
  static const hSm = SizedBox(height: sm), hMd = SizedBox(height: md), hLg = SizedBox(height: lg);
}
