import 'package:flutter/material.dart';

class SessionProvider extends ChangeNotifier {
  int? userId;
  String? username;

  bool get isLoggedIn => userId != null;

  void login(int id, String name) {
    userId = id;
    username = name;
    notifyListeners();
  }

  void logout() {
    userId = null;
    username = null;
    notifyListeners();
  }
}
