import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class SubscriptionService {
  static const String baseUrl = "http://192.168.1.70:8000/api";

  /// ✅ Submit subscription (with payment proof)
  Future<void> submitSubscription({
    required int planId,
    required File proofImage,
    required String token, // ← Add token from AuthProvider
  }) async {
    final url = Uri.parse("$baseUrl/subscription-plans/subscribe");

    final request = http.MultipartRequest('POST', url)
      ..fields['subscription_plan_id'] = planId.toString()
      ..files.add(await http.MultipartFile.fromPath(
        'payment_receipt_image',
        proofImage.path,
      ))
      ..headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      });

    final response = await request.send();

    if (response.statusCode != 201) {
      final respStr = await response.stream.bytesToString();
      throw Exception('فشل في إرسال طلب الاشتراك: $respStr');
    }
  }

  /// 🔹 Fetch all subscription plans (public)
  Future<List<dynamic>> fetchPlans() async {
    final url = Uri.parse("$baseUrl/subscription-plans");
    final response = await http.get(url, headers: {'Accept': 'application/json'});

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['plans'] ?? [];
    } else {
      throw Exception('فشل في تحميل خطط الاشتراك');
    }
  }

  /// 🔹 Fetch offline payment info (RIB)
  Future<Map<String, dynamic>?> fetchOfflinePayment() async {
    final url = Uri.parse("$baseUrl/offline-payment");
    final response = await http.get(url, headers: {'Accept': 'application/json'});

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['payment'];
    } else {
      throw Exception('فشل في تحميل معلومات الدفع');
    }
  }
}
