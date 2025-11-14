import 'package:flutter/foundation.dart';
import '../services/auth_storage.dart';
import '../services/user_service.dart'; 

class AuthProvider with ChangeNotifier {
  String? _token;
  int? _userId;
  String? _userName;
  String? _userImage;
  String? _userType;
  String? _userCity;
  String? _userWilaya;
  bool _isLoggedIn = false;

  // Getters
  String? get token => _token;
  int? get userId => _userId;
  String? get userName => _userName;
  String? get userImage => _userImage;
  String? get userType => _userType;
  String? get userCity => _userCity;
  String? get userWilaya => _userWilaya;
  bool get isLoggedIn => _isLoggedIn;

  //load saved data
  Future<void> loadUserData() async {
    _token = await AuthStorage.getToken();
    _userId = await AuthStorage.getUserId();
    _userName = await AuthStorage.getUserName();
    _userImage = await AuthStorage.getUserImage();
    _userType = await AuthStorage.getUserType();
    _userCity = await AuthStorage.getUserCity();
    _userWilaya = await AuthStorage.getUserWilaya();
    _isLoggedIn = await AuthStorage.isLoggedIn();
    notifyListeners();
  }

  //Refresh user data from API
  Future<void> refreshUserData() async {
    if (_token == null) return;

    try {
      final userService = UserService();
      final userData = await userService.getCurrentUser(token: _token!);

      _userName = userData['name'];
      _userImage = userData['image'];
      _userType = userData['user_type'];
      _userCity = userData['city'];
      _userWilaya = userData['wilaya'];

      // Update SharedPreferences 
      await AuthStorage.saveLoginData(
        token: _token!,
        userId: _userId!,
        userName: _userName!,
        userImage: _userImage,
        userType: _userType,
        city: _userCity,
        wilaya: _userWilaya,
      );

      notifyListeners();
    } catch (e) {
      debugPrint('Error refreshing user data: $e');
    }
  }

  // Login
  Future<void> login({
    required String token,
    required int userId,
    required String userName,
    String? userImage,
    String? userType,
    String? city,
    String? wilaya,
  }) async {
    await AuthStorage.saveLoginData(
      token: token,
      userId: userId,
      userName: userName,
      userImage: userImage,
      userType: userType,
      city: city,
      wilaya: wilaya,
    );

    _token = token;
    _userId = userId;
    _userName = userName;
    _userImage = userImage;
    _userType = userType;
    _userCity = city;
    _userWilaya = wilaya;
    _isLoggedIn = true;
    notifyListeners();
  }

  // Logout
  Future<void> logout() async {
    await AuthStorage.clearLoginData();
    _token = null;
    _userId = null;
    _userName = null;
    _userImage = null;
    _userType = null;
    _userCity = null;
    _userWilaya = null;
    _isLoggedIn = false;
    notifyListeners();
  }

  // Update profile image
  Future<void> updateProfileImage(String? image) async {
    await AuthStorage.updateUserImage(image);
    _userImage = image;
    notifyListeners();
  }

  // Update user type
  Future<void> updateUserType(String userType) async {
    await AuthStorage.updateUserType(userType);
    _userType = userType;
    notifyListeners();
  }

  // Update user name 
  Future<void> updateUserName(String newName) async {
    _userName = newName;
    await AuthStorage.saveLoginData(
      token: _token!,
      userId: _userId!,
      userName: newName,
      userImage: _userImage,
      userType: _userType,
      city: _userCity,
      wilaya: _userWilaya,
    );
    notifyListeners();
  }

  // Update city and wilaya
  Future<void> updateCityAndWilaya(String? city, String? wilaya) async {
    _userCity = city;
    _userWilaya = wilaya;
    await AuthStorage.saveLoginData(
      token: _token!,
      userId: _userId!,
      userName: _userName!,
      userImage: _userImage,
      userType: _userType,
      city: city,
      wilaya: wilaya,
    );
    notifyListeners();
  }

  // update any user data (used after profile edits)
Future<void> updateUserData({
  String? name,
  String? image,
  String? city,
  String? wilaya,
  String? userType,
}) async {
  if (name != null) _userName = name;
  if (image != null) _userImage = image;
  if (city != null) _userCity = city;
  if (wilaya != null) _userWilaya = wilaya;
  if (userType != null) _userType = userType;

  // ✅ Save updated info to local storage
  await AuthStorage.saveLoginData(
    token: _token!,
    userId: _userId!,
    userName: _userName!,
    userImage: _userImage,
    userType: _userType,
    city: _userCity,
    wilaya: _userWilaya,
  );

  notifyListeners();
}

}