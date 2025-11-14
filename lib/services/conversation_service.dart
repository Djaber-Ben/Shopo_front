import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

class ConversationService {
  static const String baseUrl = "http://192.168.1.70:8000/api";

  final String token;
  ConversationService({required this.token});

  Map<String, String> get _headers => {
        "Accept": "application/json",
        "Authorization": "Bearer $token",
      };

  /// Start or fetch an existing conversation
  Future<Map<String, dynamic>> startConversation({
    required int vendorId,
    required int productId,
    String? message,
    File? imageFile,
  }) async {
    var uri = Uri.parse('$baseUrl/conversations/start');
    var request = http.MultipartRequest('POST', uri);

    request.headers.addAll(_headers);
    request.fields['vendor_id'] = vendorId.toString();
    request.fields['product_id'] = productId.toString();

    if (message != null && message.isNotEmpty) {
      request.fields['message'] = message;
    }

    if (imageFile != null) {
      request.files.add(await http.MultipartFile.fromPath(
        'image',
        imageFile.path,
        contentType: MediaType('image', 'jpeg'),
      ));
    }

    final response = await request.send();
    final resBody = await http.Response.fromStream(response);

    if (resBody.statusCode == 201 || resBody.statusCode == 200) {
      final data = jsonDecode(resBody.body);
      // Return the full conversation object
      return data['conversation'];
    } else {
      throw Exception('Failed to start conversation: ${resBody.body}');
    }
  }

  /// Fetch paginated messages
  Future<List<dynamic>> getMessages(int conversationId) async {
    final res = await http.get(
      Uri.parse('$baseUrl/conversations/$conversationId/messages'),
      headers: _headers,
    );

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return List.from(data['messages']['data'] ?? []);
    } else {
      throw Exception('Failed to fetch messages: ${res.body}');
    }
  }

  /// Send a message (text or image)
  Future<Map<String, dynamic>> sendMessage({
    required int conversationId,
    String? message,
    File? imageFile,
  }) async {
    var uri = Uri.parse('$baseUrl/conversations/$conversationId/send-message');
    var request = http.MultipartRequest('POST', uri);

    request.headers.addAll(_headers);

    if (message != null && message.isNotEmpty) {
      request.fields['message'] = message;
    }

    if (imageFile != null) {
      request.files.add(await http.MultipartFile.fromPath(
        'image',
        imageFile.path,
        contentType: MediaType('image', 'jpeg'),
      ));
    }

    final response = await request.send();
    final resBody = await http.Response.fromStream(response);

    if (resBody.statusCode == 201 || resBody.statusCode == 200) {
      final data = jsonDecode(resBody.body);
      return data['data']; // Changed from data['message'] to data['data']
    } else {
      throw Exception('Failed to send message: ${resBody.body}');
    }
  }

  Future<List<dynamic>> getConversations() async {
    final res = await http.get(
      Uri.parse('$baseUrl/conversations'),
      headers: _headers,
    );

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return List.from(data['conversations']['data'] ?? []);
    } else {
      throw Exception('Failed to fetch conversations: ${res.body}');
    }
  }
}