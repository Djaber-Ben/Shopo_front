import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/product_service.dart';
import '../services/wishlist_service.dart';
import '../widgets/menu.dart';
import '../providers/auth_provider.dart';
import 'product_details_page.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class VendorProfilePage extends StatefulWidget {
  final dynamic vendor;

  const VendorProfilePage({super.key, required this.vendor});

  @override
  State<VendorProfilePage> createState() => _VendorProfilePageState();
}

class _VendorProfilePageState extends State<VendorProfilePage> {
  late Map<String, dynamic> _vendorData;
  List<dynamic> products = [];
  bool isLoadingProducts = true;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  final WishlistService _wishlistService = WishlistService();
  final Set<int> _favoriteProducts = {};
  String? _token;
  String? _lastUserName;

  @override
  void initState() {
    super.initState();
    _vendorData = widget.vendor;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      _token = authProvider.token;
      _lastUserName = authProvider.userName;
      _reloadVendorInfo();
      loadVendorProducts();
      loadWishlist();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final authProvider = Provider.of<AuthProvider>(context);

    if (_lastUserName != null && _lastUserName != authProvider.userName) {
      _lastUserName = authProvider.userName;
      _reloadVendorInfo();
    }
        if (widget.vendor != _vendorData) {
      setState(() {
        _vendorData = widget.vendor;
      });
      loadVendorProducts();
    }
  }

  Future<void> _reloadVendorInfo() async {
    try {
      final storeId = _vendorData['id'] ?? _vendorData['store_id'];
      if (storeId == null) {
        debugPrint('⚠️ No store ID found for this vendor.');
        return;
      }

      final response = await http.get(
        Uri.parse('http://192.168.1.70:8000/api/stores/$storeId'),
        headers: {'Authorization': 'Bearer $_token'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final store = data['store'];

        if (store != null) {
          setState(() {
            _vendorData = {
              ..._vendorData,
              'address': store['address'],
              'city': store['city'],
              'wilaya': store['wilaya'],
              'phone_number': store['phone_number'],
            };
          });
          debugPrint('✅ Vendor info refreshed');
        }
      } else {
        debugPrint('❌ Failed to reload vendor info: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error fetching vendor info: $e');
    }
  }

  Future<void> loadWishlist() async {
    if (_token == null) return;
    try {
      final ids = await _wishlistService.fetchWishlist(_token!);
      setState(() => _favoriteProducts.addAll(ids));
      debugPrint('✅ Wishlist loaded: $_favoriteProducts');
    } catch (e) {
      debugPrint('❌ Error loading wishlist: $e');
    }
  }

  Future<void> loadVendorProducts() async {
    try {
      final productService = ProductService();
      final storeId = _vendorData['id'] ?? _vendorData['store_id'];

      if (storeId == null) {
        debugPrint('❌ No store ID found for vendor: $_vendorData');
        setState(() {
          isLoadingProducts = false;
          products = [];
        });
        return;
      }

      final allProducts = await productService.fetchProductsByStore(storeId);
      debugPrint('✅ Loaded ${allProducts.length} products for store $storeId');

      setState(() {
        products = allProducts;
        isLoadingProducts = false;
      });
    } catch (e) {
      debugPrint('❌ Error loading products: $e');
      setState(() => isLoadingProducts = false);
    }
  }

  Future<void> _toggleFavorite(int productId, bool isFavorite) async {
    if (_token == null) {
      _showSnack('تحتاج إلى تسجيل الدخول لإضافة المفضلة.');
      return;
    }

    setState(() {
      if (isFavorite) {
        _favoriteProducts.remove(productId);
      } else {
        _favoriteProducts.add(productId);
      }
    });

    try {
      if (isFavorite) {
        await _wishlistService.removeFromWishlist(_token!, productId);
        debugPrint('🗑️ Removed $productId from wishlist');
      } else {
        await _wishlistService.addToWishlist(_token!, productId);
        debugPrint('❤️ Added $productId to wishlist');
      }
    } catch (e) {
      _showSnack('فشل تحديث المفضلة.');
      debugPrint('❌ Wishlist update failed: $e');
      setState(() {
        if (isFavorite) {
          _favoriteProducts.add(productId);
        } else {
          _favoriteProducts.remove(productId);
        }
      });
    }
  }

  Future<void> _launchMapsUrl() async {
    final addressUrl = _vendorData['address'];
    debugPrint('🗺️ Raw address value: $addressUrl');

    if (addressUrl == null ||
        addressUrl.toString().trim().isEmpty ||
        addressUrl.toString().trim().toLowerCase() == 'not specified') {
      _showSnack('لا يوجد موقع صالح لهذا البائع');
      return;
    }

    try {
      String urlString = addressUrl.toString().trim();
      if (urlString.startsWith('maps.app.goo.gl')) {
        urlString = 'https://$urlString';
      }

      Uri url;
      if (urlString.startsWith('http')) {
        url = Uri.parse(urlString);
      } else if (RegExp(r'^-?\d+\.?\d*,-?\d+\.?\d*$').hasMatch(urlString)) {
        url = Uri.parse(
          'https://www.google.com/maps/search/?api=1&query=$urlString',
        );
      } else {
        final encoded = Uri.encodeComponent(urlString);
        url = Uri.parse(
          'https://www.google.com/maps/search/?api=1&query=$encoded',
        );
      }

      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        _showSnack('تعذر فتح خرائط جوجل');
      }
    } catch (e) {
      debugPrint('❌ Error: $e');
      _showSnack('خطأ في فتح الخريطة');
    }
  }

  void _showSnack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final vendorName = _vendorData['vendor']?['name'] ?? 'بائع غير معروف';
    final vendorImage = _vendorData['vendor']?['image'];
    final storeName = _vendorData['store_name'] ?? 'متجر';
    final phone = _vendorData['phone_number'] ?? 'غير متاح';
    final rawAddress = _vendorData['address']?.toString().trim() ?? '';
    final hasValidAddress =
        rawAddress.isNotEmpty && rawAddress.toLowerCase() != 'not specified';
    final address = hasValidAddress ? 'الموقع متاح' : 'لا يوجد عنوان';

    final bannerImage = _vendorData['banner'] ?? vendorImage;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        key: _scaffoldKey,
        drawer: const Menu(),
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: theme.colorScheme.surface,
          elevation: 0,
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
        body: RefreshIndicator(
          onRefresh: () async {
            await loadVendorProducts();
            await loadWishlist();
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      height: 180,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isDark
                              ? [Colors.orange.shade700, Colors.orange.shade400]
                              : [Colors.orange.shade400, Colors.orange.shade200],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        image: bannerImage != null && bannerImage.isNotEmpty
                            ? DecorationImage(
                                image: NetworkImage(
                                  'http://192.168.1.70:8000/storage/$bannerImage',
                                ),
                                fit: BoxFit.cover,
                                colorFilter: ColorFilter.mode(
                                  Colors.black.withOpacity(isDark ? 0.5 : 0.3),
                                  BlendMode.darken,
                                ),
                              )
                            : null,
                      ),
                    ),
                    Positioned(
                      bottom: -45,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [Color(0xFFFF9800), Color(0xFFFFCC80)],
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 45,
                            backgroundImage:
                                (vendorImage != null && vendorImage.isNotEmpty)
                                    ? NetworkImage(
                                        'http://192.168.1.70:8000/storage/$vendorImage',
                                      )
                                    : null,
                            backgroundColor: theme.colorScheme.surface,
                            child: (vendorImage == null || vendorImage.isEmpty)
                                ? Text(
                                    vendorName[0].toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 38,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.orange.shade600,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 60),

                Text(
                  vendorName,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: _infoTile(Icons.phone, phone, theme, Colors.teal),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _infoTile(
                          Icons.location_on,
                          address,
                          theme,
                          Colors.redAccent,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                ElevatedButton.icon(
                  onPressed: _launchMapsUrl,
                  icon: const Icon(Icons.map),
                  label: const Text('عرض على الخريطة'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                ),

                const SizedBox(height: 25),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'المنتجات (${products.length})',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: isLoadingProducts
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(40),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      : products.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.all(20),
                              child: Text(
                                'لا توجد منتجات متاحة',
                                style: TextStyle(color: theme.hintColor),
                              ),
                            )
                          : GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 14,
                                mainAxisSpacing: 14,
                                childAspectRatio: 0.72,
                              ),
                              itemCount: products.length,
                              itemBuilder: (context, index) {
                                final product = products[index];
                                return _modernProductCard(
                                  product['id'],
                                  product['image'],
                                  product['title'],
                                  product['price'],
                                  theme,
                                );
                              },
                            ),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoTile(
    IconData icon,
    String value,
    ThemeData theme,
    Color iconColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _modernProductCard(
    int? id,
    dynamic image,
    dynamic title,
    dynamic price,
    ThemeData theme,
  ) {
    final String imageUrl = image?.toString() ?? '';
    final String productTitle = title?.toString() ?? 'منتج بدون اسم';
    final String productPrice = price?.toString() ?? '0';
    final bool isFavorite = _favoriteProducts.contains(id);
    final bool isDark = theme.brightness == Brightness.dark;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        Map<String, dynamic> productData = {
          'id': id,
          'image': image,
          'title': title,
          'price': price,
          'condition': 'Not specified',
          'description': '',
          'images': [],
        };

        if (products.isNotEmpty) {
          try {
            for (var p in products) {
              if (p is Map && p['id'] == id) {
                productData = Map<String, dynamic>.from(p);
                break;
              }
            }
          } catch (e) {
            debugPrint('⚠️ Error finding product: $e');
          }
        }

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailsPage(product: productData),
          ),
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: isDark
              ? theme.colorScheme.surfaceVariant.withOpacity(0.3)
              : theme.colorScheme.surface,
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.black.withOpacity(0.2)
                  : Colors.grey.withOpacity(0.15),
              blurRadius: 10,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  SizedBox(
                    height: 160,
                    width: double.infinity,
                    child: imageUrl.isNotEmpty
                        ? Image.network(
                            'http://192.168.1.70:8000/storage/$imageUrl',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              color: Colors.grey[300],
                              child: const Icon(
                                Icons.image_not_supported,
                                color: Colors.grey,
                                size: 50,
                              ),
                            ),
                          )
                        : Container(
                            color: Colors.grey[300],
                            child: const Icon(Icons.image, color: Colors.grey),
                          ),
                  ),
                  Container(
                    height: 160,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          Colors.black.withOpacity(0.25),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: () => _toggleFavorite(id ?? -1, isFavorite),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.black.withOpacity(0.5)
                              : Colors.white.withOpacity(0.7),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        child: Icon(
                          isFavorite ? Icons.favorite : Icons.favorite_border,
                          color: isFavorite
                              ? Colors.redAccent
                              : Colors.orangeAccent,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        productTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$productPrice DZD',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.orange.shade600,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
