import 'package:flutter/foundation.dart';

class AuthRouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}
