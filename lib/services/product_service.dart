import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class ProductService {
  static const String baseUrl = "http://192.168.1.70:8000/api";

  // ✅ Always return a List, even if backend returns a Map
  Future<List<dynamic>> getUserStores({
    required String token,
    required int userId,
  }) async {
    final url = Uri.parse("$baseUrl/user/$userId/stores");
    final response = await http.get(
      url,
      headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);

      // Normalize to always return a list
      if (decoded is List) return decoded;

      if (decoded is Map<String, dynamic>) {
        if (decoded['stores'] is List) return decoded['stores'];
        if (decoded['data'] is List) return decoded['data'];
        if (decoded['store'] is Map) return [decoded['store']];
        if (decoded['data']?['store'] is Map) {
          return [decoded['data']['store']];
        }
        return [decoded];
      }
    }

    throw Exception("GET $url -> ${response.statusCode}\n${response.body}");
  }

  // ✅ Fixed return type: always a Map
  Future<Map<String, dynamic>> createStore({
    required String token,
    required String name,
    required int userId,
    required int categoryId,
    required String phoneNumber,
    String? city,
    String? wilaya,
  }) async {
    final url = Uri.parse("$baseUrl/stores/auto-create");

    final response = await http.post(
      url,
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'store_name': name,
        'category_id': categoryId,
        'vendor_id': userId,
        'phone_number': phoneNumber,
        if (city != null && city.isNotEmpty) 'city': city,
        if (wilaya != null && wilaya.isNotEmpty) 'wilaya': wilaya,
      }),
    );

    print('Create Store Response Status: ${response.statusCode}');
    print('Create Store Response Body: ${response.body}');

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);

      if (data['store'] is Map) return Map<String, dynamic>.from(data['store']);
      if (data['data']?['store'] is Map) {
        return Map<String, dynamic>.from(data['data']['store']);
      }
      if (data is Map<String, dynamic>) return data;
    }

    throw Exception("POST $url -> ${response.statusCode}\n${response.body}");
  }

  Future<List<dynamic>> fetchProductsByStore(int storeId) async {
    try {
      final url = Uri.parse("$baseUrl/products?store_id=$storeId");
      final response = await http.get(
        url,
        headers: {'Accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['products'] is List) {
          return data['products'];
        }
        return [];
      } else {
        throw Exception('Failed to load products: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching products: $e');
    }
  }

  Future<Map<String, dynamic>> createProduct({
    required String token,
    required int storeId,
    required String title,
    required String price,
    required String status,
    required String trackQty,
    required List<File> images,
    String? categoryId,
    String? condition,
    String? description,
  }) async {
    final uri = Uri.parse("$baseUrl/product/store");
    final request = http.MultipartRequest('POST', uri);

    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json';

    request.fields['store_id'] = storeId.toString();
    request.fields['title'] = title;
    request.fields['price'] = price;
    request.fields['status'] = status;
    request.fields['track_qty'] = trackQty;
    if (categoryId != null) request.fields['category_id'] = categoryId;
    if (condition != null) request.fields['condition'] = condition;
    if (description != null && description.isNotEmpty) {
      request.fields['description'] = description;
    }

    // ✅ Send all as array 'images[]'
    for (final imageFile in images) {
      request.files.add(
        await http.MultipartFile.fromPath('images[]', imageFile.path),
      );
    }

    final response = await request.send();
    final body = await response.stream.bytesToString();

    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(body);
    }

    throw Exception("POST $uri -> ${response.statusCode}\n$body");
  }

  /// ✅ Delete a product
  Future<Map<String, dynamic>> deleteProduct({
    required int productId,
    required String token,
  }) async {
    final url = Uri.parse("$baseUrl/product/$productId");

    final response = await http.delete(
      url,
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    );

    print('Delete Product Response Status: ${response.statusCode}');
    print('Delete Product Response Body: ${response.body}');

    if (response.statusCode == 200 || response.statusCode == 204) {
      if (response.body.isNotEmpty) {
        return jsonDecode(response.body);
      }
      return {'success': true};
    }

    throw Exception("DELETE $url -> ${response.statusCode}\n${response.body}");
  }

  /// ✅ Add this method to your existing UserService class

Future<Map<String, dynamic>> updateUserProfile({
  required int userId,
  required String token,
  required String name,
  required String email,
  required String phoneNumber,
}) async {
  final url = Uri.parse('http://192.168.1.70:8000/api/user/$userId');

  final response = await http.put(
    url,
    headers: {
      'Authorization': 'Bearer $token',
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    },
    body: jsonEncode({
      'name': name,
      'email': email,
      'phone': phoneNumber,
    }),
  );

  print('Update Profile Response Status: ${response.statusCode}');
  print('Update Profile Response Body: ${response.body}');

  if (response.statusCode == 200 || response.statusCode == 201) {
    final data = jsonDecode(response.body);
    return data;
  }

  throw Exception(
    "PUT $url -> ${response.statusCode}\n${response.body}",
  );
}
}