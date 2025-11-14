import 'dart:convert';
import 'package:http/http.dart' as http;

class VendorService {
  static const String baseUrl = "http://192.168.1.70:8000/api";

  // 🔸 Fetch all vendors (fallback if no location)
  Future<List<dynamic>> fetchAllVendors() async {
    try {
      final url = Uri.parse("$baseUrl/stores");
      final response = await http.get(
        url,
        headers: {'Accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['stores'] is List) {
          return data['stores'];
        }
        return [];
      } else {
        throw Exception('Failed to load vendors: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching vendors: $e');
    }
  }

  // 🔸 Fetch vendors by category
  Future<List<dynamic>> fetchVendorsByCategory(int categoryId) async {
    try {
      final url = Uri.parse("$baseUrl/categories/$categoryId/vendors");
      final response = await http.get(
        url,
        headers: {'Accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['vendors'] is List) {
          return data['vendors'];
        }
        return [];
      } else {
        throw Exception('Failed to load vendors: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching vendors: $e');
    }
  }

  // 🧭 Fetch vendors sorted from nearest to furthest
  Future<List<dynamic>> fetchNearbyVendors({
    required double latitude,
    required double longitude,
    double radius = 50, // optional radius in km
  }) async {
    try {
      final url = Uri.parse(
          "$baseUrl/stores/nearby?latitude=$latitude&longitude=$longitude&radius=$radius");

      print('🌍 Fetching nearby vendors: $url');

      final response = await http.get(
        url,
        headers: {'Accept': 'application/json'},
      );

      print('🔹 Response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final stores = json['stores'] ?? [];

        print('✅ Nearby vendors loaded: ${stores.length}');
        return stores;
      } else {
        print('❌ Failed to load nearby vendors: ${response.body}');
        throw Exception(
            'Failed to load nearby vendors: ${response.statusCode}');
      }
    } catch (e) {
      print('⚠️ Error fetching nearby vendors: $e');
      rethrow;
    }
  }
}
