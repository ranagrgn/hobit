import 'package:flutter/widgets.dart';

extension Motion on BuildContext {
  /// True when the phone asks for less motion. Android reports this as
  /// "disable animations"; the iPhone's "Reduce Motion" is a separate setting.
  bool get reduceMotion =>
      MediaQuery.disableAnimationsOf(this) ||
      View.of(this).platformDispatcher.accessibilityFeatures.reduceMotion;
}
