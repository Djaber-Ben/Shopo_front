import 'dart:convert';
import 'package:http/http.dart' as http;

class StoreService {
  static const String baseUrl = "http://192.168.1.70:8000/api";
  // final String baseUrl = "http://192.168.1.10:8000/api"; // 🟡 replace with your Laravel server IP

  Future<Map<String, dynamic>> fetchStoreCreationData(String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl/stores/create'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load store creation data: ${response.body}');
    }
  }
}
