import 'dart:convert';
import 'package:http/http.dart' as http;

class WishlistService {
  final String baseUrl = 'http://192.168.1.70:8000/api';

  Future<List<int>> fetchWishlist(String token) async {
    final res = await http.get(
      Uri.parse('$baseUrl/wishlist'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      final List<dynamic> items = data['wishlist'] ?? data['data'] ?? [];
      return items
          .map<int>((item) => item['product_id'] ?? item['id'])
          .whereType<int>()
          .toList();
    } else {
      throw Exception('Failed to load wishlist');
    }
  }

  Future<List<dynamic>> fetchWishlistFull(String token) async {
  final url = Uri.parse('$baseUrl/wishlist');
  final response = await http.get(url, headers: {
    'Authorization': 'Bearer $token',
    'Accept': 'application/json',
  });

  if (response.statusCode == 200) {
    final decoded = jsonDecode(response.body);
    if (decoded['wishlist'] is List) {
      return decoded['wishlist'];
    }
  }

  throw Exception('Failed to fetch wishlist: ${response.body}');
}


  Future<void> addToWishlist(String token, int productId) async {
  final res = await http.post(
    Uri.parse('$baseUrl/wishlist/store'),
    headers: {
      'Authorization': 'Bearer $token',
      'Accept': 'application/json',
    },
    body: {
      'product_id': productId.toString(),
    },
  );

  print('🔹 Add to wishlist response: ${res.statusCode}');
  print('🔹 Body: ${res.body}');

  if (res.statusCode != 200 && res.statusCode != 201) {
    throw Exception('Failed to add product to wishlist');
  }
}

  Future<void> removeFromWishlist(String token, int productId) async {
    final res = await http.delete(
      Uri.parse('$baseUrl/wishlist/$productId'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (res.statusCode != 200 && res.statusCode != 204) {
      throw Exception('Failed to remove product from wishlist');
    }
  }
}
