import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/subscription_service.dart';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';

class SubscriptionPage extends StatefulWidget {
  const SubscriptionPage({super.key});

  @override
  State<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<SubscriptionPage>
    with SingleTickerProviderStateMixin {
  final SubscriptionService _service = SubscriptionService();
  List<dynamic> plans = [];
  bool isLoading = true;

  late AnimationController _controller;
  late Animation<Color?> _borderAnimation;

  @override
  void initState() {
    super.initState();
    loadPlans();

    _controller = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);

    _borderAnimation = ColorTween(
      begin: Colors.orange.shade400,
      end: Colors.deepOrangeAccent,
    ).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> loadPlans() async {
    try {
      final result = await _service.fetchPlans();
      setState(() {
        plans = result;
        isLoading = false;
      });
    } catch (e) {
      debugPrint("Error loading plans: $e");
      setState(() => isLoading = false);
    }
  }

  void showRibDialog(Map<String, dynamic> plan) async {
    final ribData = await _service.fetchOfflinePayment();
    if (ribData == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("لم يتم العثور على معلومات الدفع")),
      );
      return;
    }

    File? proofImage;
    final ImagePicker picker = ImagePicker();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                title: Text("تفعيل الخطة: ${plan['name'] ?? ''}"),
                content: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "لإتمام تفعيل هذه الخطة، يرجى تحويل المبلغ إلى حساب CCP التالي:",
                        style: TextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        "الاسم: ${ribData['name']} ${ribData['family_name']}",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text("RIB: ${ribData['rip']}"),
                      const SizedBox(height: 10),
                      TextButton.icon(
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: ribData['rip'].toString()),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text("تم نسخ رقم RIB إلى الحافظة"),
                              backgroundColor: Colors.orange,
                            ),
                          );
                        },
                        icon: const Icon(Icons.copy, color: Colors.orange),
                        label: const Text(
                          "نسخ رقم RIB",
                          style: TextStyle(color: Colors.orange),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        "بعد التحويل، قم بإرفاق صورة إثبات الدفع ثم اضغط على إرسال الطلب.",
                        style: TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 12),

                      // 🖼️ Image upload area
                      Center(
                        child: GestureDetector(
                          onTap: () async {
                            final picked = await picker.pickImage(
                              source: ImageSource.gallery,
                            );
                            if (picked != null) {
                              setState(() {
                                proofImage = File(picked.path);
                              });
                            }
                          },
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: 350,
                              minWidth: 200,
                            ),
                            child: Container(
                              height: 150,
                              decoration: BoxDecoration(
                                color: Colors.orange.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.orange,
                                  width: 1.5,
                                ),
                              ),
                              child: proofImage == null
                                  ? const Center(
                                      child: Text(
                                        "اضغط لاختيار صورة إثبات الدفع",
                                        style: TextStyle(color: Colors.orange),
                                        textAlign: TextAlign.center,
                                      ),
                                    )
                                  : ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.file(
                                        proofImage!,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("إغلاق"),
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.send),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    label: const Text("إرسال الطلب"),
                    onPressed: () async {
                      if (proofImage == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("يرجى اختيار صورة إثبات الدفع أولاً"),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                        return;
                      }

                      // Save context and token before async operations
                      final navigator = Navigator.of(context);
                      final messenger = ScaffoldMessenger.of(context);
                      final token = Provider.of<AuthProvider>(
                        context,
                        listen: false,
                      ).token!;

                      navigator.pop(); // close dialog

                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text("جاري إرسال الطلب..."),
                          backgroundColor: Colors.orange,
                        ),
                      );

                      try {
                        await _service.submitSubscription(
                          planId: plan['id'],
                          proofImage: proofImage!,
                          token: token,
                        );

                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text("✅ تم إرسال طلب الاشتراك بنجاح"),
                            backgroundColor: Colors.green,
                          ),
                        );
                      } catch (e) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text("حدث خطأ أثناء الإرسال: $e"),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final isDark = themeProvider.isDarkMode;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("خطط الاشتراك"),
          centerTitle: true,
          backgroundColor: isDark ? Colors.black : Colors.orange.shade600,
        ),
        body: isLoading
            ? const Center(child: CircularProgressIndicator())
            : plans.isEmpty
            ? const Center(child: Text("لا توجد خطط متاحة حالياً"))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: plans.length,
                itemBuilder: (context, index) {
                  final plan = plans[index];
                  return AnimatedBuilder(
                    animation: _borderAnimation,
                    builder: (context, _) {
                      return Container(
                        margin: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _borderAnimation.value!,
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: _borderAnimation.value!.withOpacity(0.2),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                          gradient: LinearGradient(
                            colors: isDark
                                ? [Colors.grey.shade900, Colors.black87]
                                : [Colors.orange.shade50, Colors.white],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                plan['name'] ?? '',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: isDark
                                      ? Colors.orange.shade300
                                      : Colors.deepOrange,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                plan['description'] ?? 'لا يوجد وصف متاح',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: isDark
                                      ? Colors.white70
                                      : Colors.grey.shade800,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                "${plan['price']} دج / ${plan['duration_days'] ?? 'غير محدد'} يوم",
                                style: TextStyle(
                                  fontSize: 16,
                                  color: isDark ? Colors.white : Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 15),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: ElevatedButton(
                                  onPressed: () {
                                    if (!authProvider.isLoggedIn ||
                                        authProvider.userType != 'vendor') {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            '❌ الاشتراك متاح فقط للبائعين',
                                          ),
                                          backgroundColor: Colors.redAccent,
                                        ),
                                      );
                                      return;
                                    }
                                    showRibDialog(plan);
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.orange,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 25,
                                      vertical: 10,
                                    ),
                                  ),
                                  child: const Text(
                                    "اختيار الخطة",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}