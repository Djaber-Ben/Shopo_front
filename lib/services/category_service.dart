import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/api_constants.dart';

class CategoryService {
  static const String baseUrl = "http://192.168.1.70:8000/api/categories";
  Future<List<dynamic>> fetchCategories() async {
    try {
      final response = await http.get(Uri.parse('${ApiConstants.baseUrl}/categories'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to load categories. Status: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching categories: $e');
    }
  }
}
