import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../services/vault_manager.dart';

class AuthProvider extends ChangeNotifier {
  final _vault = VaultManager();
  final _storage = const FlutterSecureStorage();

  int? userId;
  String? username;

  bool get isLoggedIn => userId != null;

  Future<bool> initFromStorage() async {
    final idStr = await _storage.read(key: 'user_id');
    final name = await _storage.read(key: 'username');
    if (idStr != null) {
      userId = int.tryParse(idStr);
      username = name;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> register(String usernameInput, String password, {String? fullName}) async {
    final id = await _vault.registerUser(usernameInput, password, fullName: fullName);
    if (id != null) {
      await _storage.write(key: 'user_id', value: id.toString());
      await _storage.write(key: 'username', value: usernameInput);
      userId = id;
      username = usernameInput;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> login(String usernameInput, String password) async {
    final user = await _vault.loginUser(usernameInput, password);
    if (user != null) {
      userId = user['id'] as int;
      username = user['username'] as String;
      await _storage.write(key: 'user_id', value: userId.toString());
      await _storage.write(key: 'username', value: username);
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> continueAsGuest(String displayName) async {
    final id = await _vault.createGuestUser(displayName);
    userId = id;
    username = displayName;
    await _storage.write(key: 'user_id', value: id.toString());
    await _storage.write(key: 'username', value: displayName);
    notifyListeners();
    return true;
  }

  Future<void> logout() async {
    userId = null;
    username = null;
    await _storage.delete(key: 'user_id');
    await _storage.delete(key: 'username');
    notifyListeners();
  }
}
