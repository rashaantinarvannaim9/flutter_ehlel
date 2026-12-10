import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppLanguage { en, mn }

class LocaleProvider extends ChangeNotifier {
  static const String _key = 'app_language';

  AppLanguage _language = AppLanguage.mn;

  AppLanguage get language => _language;
  Locale get locale => Locale(_language.name);

  LocaleProvider() {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_key);
    _language = AppLanguage.values.firstWhere(
      (l) => l.name == code,
      orElse: () => AppLanguage.mn,
    );
    notifyListeners();
  }

  Future<void> setLanguage(AppLanguage lang) async {
    if (_language == lang) return;
    _language = lang;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, lang.name);
    notifyListeners();
  }
}
