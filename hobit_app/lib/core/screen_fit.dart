import 'package:flutter/widgets.dart';

/// Two sizes for the same screen: roomy when the phone is upright, compact
/// when it lies on its side and there is little height.
extension ScreenFit on BuildContext {
  static const _compactHeight = 500.0;

  bool get isCompact => MediaQuery.sizeOf(this).height < _compactHeight;

  T fit<T>(T roomy, T compact) => isCompact ? compact : roomy;
}
