import 'package:shared_preferences/shared_preferences.dart';

class AuthStorage {
  static const String _tokenKey = 'auth_token';
  static const String _userIdKey = 'user_id';
  static const String _userNameKey = 'user_name';
  static const String _userImageKey = 'user_image';
  static const String _userTypeKey = 'user_type';
  static const String _userCityKey = 'user_city';
  static const String _userWilayaKey = 'user_wilaya';

  // Save login data
  static Future<void> saveLoginData({
    required String token,
    required int userId,
    required String userName,
    String? userImage,
    String? userType,
    String? city,
    String? wilaya,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setInt(_userIdKey, userId);
    await prefs.setString(_userNameKey, userName);
    if (userImage != null) {
      await prefs.setString(_userImageKey, userImage);
    }
    if (userType != null) {
      await prefs.setString(_userTypeKey, userType);
    }
    if (city != null) {
      await prefs.setString(_userCityKey, city);
    }
    if (wilaya != null) {
      await prefs.setString(_userWilayaKey, wilaya);
    }
  }

  // Get token
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  // Get user ID
  static Future<int?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_userIdKey);
  }

  // Get user name
  static Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userNameKey);
  }

  // Get user image
  static Future<String?> getUserImage() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userImageKey);
  }

  // Get user type
  static Future<String?> getUserType() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userTypeKey);
  }

  // Get user city
  static Future<String?> getUserCity() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userCityKey);
  }

  // Get user wilaya
  static Future<String?> getUserWilaya() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userWilayaKey);
  }

  // Check if logged in
  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  // Clear all data (logout)
  static Future<void> clearLoginData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userIdKey);
    await prefs.remove(_userNameKey);
    await prefs.remove(_userImageKey);
    await prefs.remove(_userTypeKey);
    await prefs.remove(_userCityKey);
    await prefs.remove(_userWilayaKey);
  }

  // ✅ Update user image
  static Future<void> updateUserImage(String? image) async {
    final prefs = await SharedPreferences.getInstance();
    if (image != null) {
      await prefs.setString(_userImageKey, image);
    } else {
      await prefs.remove(_userImageKey);
    }
  }

  // ✅ Update user type
  static Future<void> updateUserType(String userType) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userTypeKey, userType);
  }

  // ✅ NEW: Update user name
  static Future<void> updateUserName(String userName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userNameKey, userName);
  }

  // ✅ NEW: Update city and wilaya
  static Future<void> updateCityAndWilaya(String? city, String? wilaya) async {
    final prefs = await SharedPreferences.getInstance();
    if (city != null && city.isNotEmpty) {
      await prefs.setString(_userCityKey, city);
    } else {
      await prefs.remove(_userCityKey);
    }
    if (wilaya != null && wilaya.isNotEmpty) {
      await prefs.setString(_userWilayaKey, wilaya);
    } else {
      await prefs.remove(_userWilayaKey);
    }
  }
}