import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/api_constants.dart';

class WilayaService {
  Future<List<dynamic>> fetchWilayas() async {
    try {
      final response = await http.get(
        Uri.parse("${ApiConstants.baseUrl}/wilaya"),
      );

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        return jsonData['wilayas']; // matches your Laravel return
      } else {
        throw Exception("Failed to load wilayas: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Error loading wilayas: $e");
    }
  }
}
