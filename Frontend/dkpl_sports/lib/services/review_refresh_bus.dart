import 'package:flutter/foundation.dart';

class ReviewRefreshBus {
  ReviewRefreshBus._();

  static final ValueNotifier<int> tick = ValueNotifier<int>(0);

  static void notifyChanged() {
    tick.value++;
  }
}
