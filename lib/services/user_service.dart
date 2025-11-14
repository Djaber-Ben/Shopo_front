import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class UserService {
  static const String baseUrl = "http://192.168.1.70:8000/api";

  // ✅ Register
  Future<Map<String, dynamic>> registerUser({
    required String name,
    required String email,
    required String phoneNumber,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse("$baseUrl/register"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "name": name,
        "email": email,
        "password": password,
        "password_confirmation": password,
        "phone_number": phoneNumber,
      }),
    );

    if (response.statusCode == 201) {
      return jsonDecode(response.body);
    } else {
      throw Exception("Failed to register user: ${response.body}");
    }
  }

  // ✅ Login
  Future<Map<String, dynamic>> loginUser({
    required String email,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse("$baseUrl/login"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "email": email,
        "password": password,
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception("Login failed: ${response.body}");
    }
  }

  // ✅ Update user type to vendor
  Future<Map<String, dynamic>> updateUserTypeToVendor({
    required String token,
  }) async {
    final response = await http.post(
      Uri.parse("$baseUrl/user/update-type"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode({
        "user_type": "vendor",
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception("Failed to update user type: ${response.body}");
    }
  }

  // ✅ Get current user data
  Future<Map<String, dynamic>> getCurrentUser({
    required String token,
  }) async {
    final response = await http.get(
      Uri.parse("$baseUrl/user"),
      headers: {
        "Authorization": "Bearer $token",
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception("Failed to get user data: ${response.body}");
    }
  }

  // ✅ FIXED: Update user profile AND store
  Future<Map<String, dynamic>> updateUserProfile({
    required int userId,
    required String token,
    required String name,
    required String email,
    required String phoneNumber,
    String? address,
    String? city,
    String? wilaya,
    int? wilaya_id,
    int? city_id,
  }) async {
    try {
      final data = {
      "_method": "PUT",
      "name": name,
      "email": email,
      "phone_number": phoneNumber,
      if (address != null && address.isNotEmpty) "address": address,
      if (city != null && city.isNotEmpty) "city": city,
      if (wilaya != null && wilaya.isNotEmpty) "wilaya": wilaya,
      if (wilaya_id != null) "wilaya_id": wilaya_id,
      if (city_id != null) "commune_id": city_id,
    };

    // ✅ Print separately
    print("📤 Sending data: ${jsonEncode(data)}");

    final userResponse = await http.post(
      Uri.parse("$baseUrl/user/$userId"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode(data),
    );

      if (userResponse.statusCode != 200) {
        throw Exception("Failed to update user: ${userResponse.body}");
      }

      debugPrint('✅ User updated successfully');
      final userData = jsonDecode(userResponse.body);

      // 2️⃣ Get user's stores
      final storesResponse = await http.get(
        Uri.parse("$baseUrl/stores/user/$userId"),
        headers: {
          "Authorization": "Bearer $token",
          "Accept": "application/json",
        },
      );

      // 3️⃣ If user has stores, update the first one
      if (storesResponse.statusCode == 200) {
        final storesData = jsonDecode(storesResponse.body);
        final stores = storesData['stores'] as List?;

        if (stores != null && stores.isNotEmpty) {
          final store = stores[0];
          final storeId = store['id'];
          
          // ✅ CRITICAL FIX: Use store's phone_number, not user's
          final storePhoneNumber = store['phone_number'] ?? phoneNumber;
          
          debugPrint('🏪 Updating store #$storeId');

          // Update store with new data
          final storeUpdateResponse = await http.post(
            Uri.parse("$baseUrl/stores/$storeId"),
            headers: {
              "Content-Type": "application/json",
              "Authorization": "Bearer $token",
              "Accept": "application/json",
            },
            body: jsonEncode({
              "_method": "PUT",
              "store_name": store['store_name'] ?? "$name's Store",
              "phone_number": storePhoneNumber, // ✅ Use store's phone
              if (address != null && address.isNotEmpty) "address": address,
              if (address != null && address.isNotEmpty) "address_url": address,
              if (city != null && city.isNotEmpty) "city": city,
              if (wilaya != null && wilaya.isNotEmpty) "wilaya": wilaya,
              if (wilaya_id != null) "wilaya_id": wilaya_id,
              if (city_id != null) "commune_id": city_id,
            }),
          );

          if (storeUpdateResponse.statusCode == 200) {
            debugPrint('✅ Store updated successfully');
          } else {
            debugPrint('⚠️ Store update warning: ${storeUpdateResponse.body}');
          }
        } else {
          debugPrint('ℹ️ User has no stores to update');
        }
      }

      return userData;
    } catch (e) {
      debugPrint('❌ Update failed: $e');
      throw Exception("Failed to update profile: $e");
    }
  }
  
}