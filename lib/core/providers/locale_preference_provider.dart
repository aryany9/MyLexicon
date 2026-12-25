import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final localePreferenceProvider =
    NotifierProvider<LocalePreferenceNotifier, String>(
  LocalePreferenceNotifier.new,
);

class LocalePreferenceNotifier extends Notifier<String> {
  static const _key = 'app_locale';
  SharedPreferences? _prefs;

  @override
  String build() {
    _init();
    return 'system';
  }

  Future<void> _init() async {
    _prefs = await SharedPreferences.getInstance();
    if (!ref.mounted) return;
    state = _prefs?.getString(_key) ?? 'system';
  }

  Future<void> setLocale(String code) async {
    state = code;
    await _prefs?.setString(_key, code);
  }
}
