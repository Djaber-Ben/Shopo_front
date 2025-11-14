import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/api_constants.dart';

class SliderService {
  Future<List<dynamic>> fetchSliders() async {
    try {
      final response = await http.get(Uri.parse(ApiConstants.sliders));
      print('🔹 Response status: ${response.statusCode}');
      print('🔹 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ Parsed sliders: $data');
        return data;
      } else {
        throw Exception('Failed to load sliders: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error fetching sliders: $e');
      rethrow;
    }
  }
}
