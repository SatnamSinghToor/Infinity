import 'package:flutter/widgets.dart';

extension SafeSetState<T extends StatefulWidget> on State<T> {
  void safeSetState(VoidCallback fn) {
    // ignore: invalid_use_of_protected_member
    if (mounted) setState(fn);
  }
}
