import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Persists a device-scoped anonymous token so customers can track
/// "حجوزاتي" (My Bookings) in real time without needing an account login.
class ClientTokenService {
  ClientTokenService(this._prefs);

  static const _tokenKey = 'ehgzly_client_token_v1';
  static const _nameKey = 'ehgzly_last_customer_name';
  static const _phoneKey = 'ehgzly_last_customer_phone';

  final SharedPreferences _prefs;
  final Uuid _uuid = const Uuid();

  Future<String> getOrCreateToken() async {
    final existing = _prefs.getString(_tokenKey);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final generated = _uuid.v4();
    await _prefs.setString(_tokenKey, generated);
    return generated;
  }

  String? get lastCustomerName => _prefs.getString(_nameKey);
  String? get lastCustomerPhone => _prefs.getString(_phoneKey);

  Future<void> saveLastCustomerInfo({
    required String name,
    required String phone,
  }) async {
    await _prefs.setString(_nameKey, name.trim());
    await _prefs.setString(_phoneKey, phone.trim());
  }
}
