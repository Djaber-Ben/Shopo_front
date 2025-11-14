import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'package:flutter/material.dart';
import '../widgets/menu.dart';
import '../services/conversation_service.dart';
import 'chat_page.dart';

class ProductDetailsPage extends StatefulWidget {
  final dynamic product;

  const ProductDetailsPage({super.key, required this.product});

  @override
  State<ProductDetailsPage> createState() => _ProductDetailsPageState();
}

class _ProductDetailsPageState extends State<ProductDetailsPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _currentPage = 0;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openFullScreenViewer(List<String> allImages, int initialIndex) {
    showDialog(
      context: context,
      builder: (context) {
        return GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Scaffold(
            backgroundColor: Colors.black,
            body: Stack(
              alignment: Alignment.center,
              children: [
                PageView.builder(
                  controller: PageController(initialPage: initialIndex),
                  itemCount: allImages.length,
                  itemBuilder: (context, index) {
                    final imageUrl = allImages[index];
                    return InteractiveViewer(
                      child: Center(
                        child: Image.network(
                          'http://192.168.1.70:8000/storage/$imageUrl',
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.broken_image,
                            color: Colors.white70,
                            size: 100,
                          ),
                        ),
                      ),
                    );
                  },
                ),
                Positioned(
                  top: 40,
                  left: 20,
                  child: IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final product = widget.product;

    // ✅ Extract product info safely
    final String mainImage = (product['image'] ?? '').toString();
    final List<String> extraImages = [];

    if (product['images'] is List) {
      for (final img in product['images']) {
        if (img is Map &&
            img['image'] != null &&
            img['image'].toString().isNotEmpty) {
          extraImages.add(img['image'].toString());
        }
      }
    }

    final List<String> allImages = {
      if (mainImage.isNotEmpty) mainImage,
      ...extraImages,
    }.toList();

    final String title = product['title'] ?? 'منتج بدون عنوان';
    final String price = product['price']?.toString() ?? '0';
    final String description =
        (product['description']?.toString().trim().isNotEmpty ?? false)
        ? product['description']
        : 'لا يوجد وصف.';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        key: _scaffoldKey,
        drawer: const Menu(),
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          elevation: 0,
          backgroundColor: theme.colorScheme.surface,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            color: theme.colorScheme.onSurface,
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.menu_rounded),
              color: theme.colorScheme.onSurface,
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
            ),
          ],
        ),
        body: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 🖼️ Clickable Product Images
              SizedBox(
                height: MediaQuery.of(context).size.height * 0.5,
                width: double.infinity,
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    PageView.builder(
                      controller: _pageController,
                      itemCount: allImages.length,
                      onPageChanged: (index) {
                        setState(() => _currentPage = index);
                      },
                      itemBuilder: (context, index) {
                        final imageUrl = allImages[index];
                        return GestureDetector(
                          onTap: () => _openFullScreenViewer(allImages, index),
                          child: imageUrl.isNotEmpty
                              ? Image.network(
                                  'http://192.168.1.70:8000/storage/$imageUrl',
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                  errorBuilder: (_, __, ___) => Container(
                                    color: Colors.grey[300],
                                    child: const Icon(
                                      Icons.image_not_supported,
                                      size: 60,
                                    ),
                                  ),
                                )
                              : Container(
                                  color: Colors.grey[300],
                                  child: const Icon(Icons.image, size: 60),
                                ),
                        );
                      },
                    ),

                    // 🔘 Page Indicators
                    Positioned(
                      bottom: 8,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(allImages.length, (index) {
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            height: 6,
                            width: _currentPage == index ? 18 : 6,
                            decoration: BoxDecoration(
                              color: _currentPage == index
                                  ? Colors.orange
                                  : Colors.grey.withOpacity(0.4),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // 🏷️ Product Title
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // 💰 Price
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  '$price DZD',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.orange,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // 📨 Send Seller a Message Button
              Center(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: const Text("إرسال رسالة إلى البائع"),
                  onPressed: () async {
                    final auth = Provider.of<AuthProvider>(context, listen: false);
                    if (!auth.isLoggedIn) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("الرجاء تسجيل الدخول أولا.")),
                      );
                      return;
                    }

                    try {
                      final service = ConversationService(token: auth.token!);

                      // Try multiple ways to get vendor_id
                      int vendorId = 0;

                      // Check in store first
                      if (product['store'] != null && product['store'] is Map) {
                        vendorId = product['store']['vendor_id'] ?? 0;
                      }

                      // Fallback to direct vendor_id
                      if (vendorId == 0) {
                        vendorId = product['vendor_id'] ?? 0;
                      }

                      // Fallback to user_id (if product has user_id field)
                      if (vendorId == 0) {
                        vendorId = product['user_id'] ?? 0;
                      }

                      final productId = product['id'] ?? 0;

                      if (vendorId == 0 || productId == 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              "بيانات المنتج غير صالحة. البائع: $vendorId، المنتج: $productId\n"
                              "بيانات المنتج: ${product.toString()}",
                            ),
                          ),
                        );
                        return;
                      }

                      // Show loading
                      if (!context.mounted) return;
                      showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (context) =>
                            const Center(child: CircularProgressIndicator()),
                      );

                      final conversation = await service.startConversation(
                        vendorId: vendorId,
                        productId: productId,
                      );

                      if (!context.mounted) return;
                      Navigator.pop(context); // Close loading dialog

                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ChatPage(),
                          settings: RouteSettings(
                            arguments: ChatPageArgs(
                              conversationId: conversation['id'],
                              vendorId: vendorId,
                              productId: productId,
                              productName: product['title'] ?? 'منتج بدون عنوان',
                              productImageUrl: product['image'] != null
                                  ? "http://192.168.1.70:8000/storage/${product['image']}"
                                  : 'https://via.placeholder.com/150',
                            ),
                          ),
                        ),
                      );
                    } catch (e) {
                      if (!context.mounted) return;
                      Navigator.pop(context); // Close loading dialog if open

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text("فشل بدء المحادثة: $e"),
                          duration: const Duration(seconds: 4),
                        ),
                      );
                    }
                  },
                ),
              ),

              const SizedBox(height: 30),

              // 📝 Description
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'الوصف',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  description,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.8),
                    height: 1.4,
                  ),
                ),
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
