import 'package:flutter/widgets.dart';

import 'rova_controller.dart';

class RovaScope extends InheritedNotifier<RovaController> {
  const RovaScope({
    super.key,
    required RovaController controller,
    required super.child,
  }) : super(notifier: controller);

  static RovaController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<RovaScope>();
    assert(scope != null, 'RovaScope is missing');
    return scope!.notifier!;
  }
}
