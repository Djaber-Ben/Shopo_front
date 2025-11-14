import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/menu.dart';
import 'chat_list_page.dart';
import 'favorites_page.dart';
import 'profile_page.dart';
import 'vendor_profile_page.dart';
import '../services/slider_service.dart';
import '../services/category_service.dart';
import '../services/WilayaService.dart';
import '../services/vendor_service.dart';
import 'add_product_page.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  final TextEditingController _searchController = TextEditingController();
  List<dynamic> sliders = [];
  List<dynamic> categories = [];
  List<dynamic> vendors = [];
  List<dynamic> filteredVendors = [];
  List<dynamic> wilayas = [];

  bool isWilayasLoading = true;
  bool isLoading = true;
  bool isCategoriesLoading = true;
  bool isVendorsLoading = true;

  int? _selectedWilayaId;
  int? _selectedCategoryId;

  final PageController _pageController = PageController();
  int _currentPage = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _handleLocationPermission();
    loadSliders();
    loadWilayas();
    loadCategories();
    loadVendors();

    _searchController.addListener(() {
      _filterVendorsByName(_searchController.text);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      authProvider.addListener(_onAuthChanged);
    });
  }

  @override
  void dispose() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    authProvider.removeListener(_onAuthChanged);

    _timer?.cancel();
    _pageController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onAuthChanged() {
    if (mounted) {
      loadVendors();
      setState(() {});
    }
  }

  Future<void> loadVendors() async {
    try {
      final position = await Geolocator.getCurrentPosition();
      final data = await VendorService().fetchNearbyVendors(
        latitude: position.latitude,
        longitude: position.longitude,
      );

      setState(() {
        vendors = data;
        filteredVendors = data;
        isVendorsLoading = false;
      });
    } catch (e) {
      debugPrint('❌ Error loading vendors: $e');
      setState(() => isVendorsLoading = false);
    }
  }

  Future<void> loadWilayas() async {
    try {
      final data = await WilayaService().fetchWilayas();
      setState(() {
        wilayas = data;
        isWilayasLoading = false;
      });
    } catch (e) {
      debugPrint("Error loading wilayas: $e");
      setState(() => isWilayasLoading = false);
    }
  }

  Future<void> loadCategories() async {
    try {
      final data = await CategoryService().fetchCategories();
      setState(() {
        categories = data;
        isCategoriesLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading categories: $e');
      setState(() => isCategoriesLoading = false);
    }
  }

  Future<void> loadSliders() async {
    try {
      final data = await SliderService().fetchSliders();
      setState(() {
        sliders = data;
        isLoading = false;
      });

      if (sliders.isNotEmpty) {
        _timer = Timer.periodic(const Duration(seconds: 5), (Timer timer) {
          if (_currentPage < sliders.length - 1) {
            _currentPage++;
          } else {
            _currentPage = 0;
          }

          if (mounted && _pageController.hasClients) {
            _pageController.animateToPage(
              _currentPage,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOut,
            );
          }
        });
      }
    } catch (e) {
      debugPrint('Error loading sliders: $e');
      setState(() => isLoading = false);
    }
  }

  Future<void> _handleLocationPermission() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enable location services.')),
      );
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location permission is required.')),
        );
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Permission permanently denied. Enable in settings.'),
        ),
      );
      return;
    }

    await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
  }

  void _applyFilters() {
    setState(() {
      filteredVendors = vendors.where((v) {
        final matchesWilaya = _selectedWilayaId == null ||
            v['wilaya_id'] == _selectedWilayaId;

        final matchesCategory = _selectedCategoryId == null ||
            v['category_id'] == _selectedCategoryId;

        return matchesWilaya && matchesCategory;
      }).toList();
    });
  }

  void _filterVendorsByWilaya(int wilayaId) {
    setState(() {
      _selectedWilayaId = wilayaId;
    });
    _applyFilters();
  }

  void _filterVendorsByCategory(int categoryId) {
    setState(() {
      _selectedCategoryId = categoryId;
    });
    _applyFilters();
  }

  // void _filterVendorsByWilaya(int wilayaId) {
  //   setState(() {
  //     _selectedWilayaId = wilayaId;
  //     filteredVendors = vendors.where((v) => v['wilaya_id'] == wilayaId).toList();
  //   });
  // }

  // void _filterVendorsByCategory(int categoryId) {
  //   setState(() {
  //     _selectedCategoryId = categoryId;
  //     filteredVendors = vendors.where((v) => v['category_id'] == categoryId).toList();
  //   });
  // }

  Future<void> _refreshHome() async {
    setState(() {
      _selectedWilayaId = null;
      _selectedCategoryId = null;
      filteredVendors = vendors;
      _searchController.clear();
    });
  }

  void _filterVendorsByName(String query) {
    if (query.isEmpty) {
      setState(() => filteredVendors = vendors);
      return;
    }

    final lowerQuery = query.toLowerCase();

    setState(() {
      filteredVendors = vendors.where((v) {
        final vendorName = (v['vendor']?['name'] ?? v['name'] ?? '').toString().toLowerCase();
        return vendorName.contains(lowerQuery);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        key: _scaffoldKey,
        drawer: const Menu(),
        body: RefreshIndicator(
          onRefresh: _refreshHome,
          child: _currentIndex == 0
              ? _buildHomePage()
              : _currentIndex == 1
                  ? const ChatListPage()
                  : _currentIndex == 2
                      ? const FavoritesPage()
                      : const ProfilePage(),
        ),
        bottomNavigationBar: CustomBottomNavBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() => _currentIndex = index);
          },
        ),
      ),
    );
  }

  Widget _buildHomePage() {
    final authProvider = Provider.of<AuthProvider>(context);
    final isLoggedIn = authProvider.isLoggedIn;

    return SafeArea(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                  icon: const Icon(Icons.menu, color: Colors.orange, size: 30),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(color: Colors.orange, width: 2.5),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(25),
                      child: TextField(
                        controller: _searchController,
                        textDirection: TextDirection.rtl,
                        decoration: const InputDecoration(
                          filled: true,
                          hintText: 'ابحث عن المتاجر...',
                          prefixIcon: Icon(Icons.search, color: Colors.orange),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (isLoggedIn)
              Row(
                children: [
                  _buildButton(
                    context,
                    'بيع',
                    Icons.edit,
                    onPressed: () async {
                      final created = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AddProductPage(),
                        ),
                      );
                      if (created == true) {
                        await loadVendors();
                        setState(() {});
                      }
                    },
                  ),
                ],
              ),
            const SizedBox(height: 16),

            _buildSliderSection(), // ✅ Updated Clickable Slider

            const SizedBox(height: 20),
            _buildWilayaSection(),
            const SizedBox(height: 20),
            _buildCategorySection(),
            const SizedBox(height: 20),
            Row(
              children: const [
                Icon(Icons.store, color: Colors.orange, size: 28),
                SizedBox(width: 8),
                Text('المتاجر', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.orange)),
              ],
            ),
            const SizedBox(height: 16),
            _buildVendorsGrid(),
          ],
        ),
      ),
    );
  }

  // ✅ FULLY UPDATED SLIDER WITH CLICKABLE LINKS
  Widget _buildSliderSection() {
    return Container(
      height: 180,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Colors.grey[200],
      ),
      child: isLoading
          ? const Center(child: CircularProgressIndicator())
          : sliders.isEmpty
              ? const Center(child: Text('لا توجد شرائح متاحة'))
              : PageView.builder(
                  controller: _pageController,
                  itemCount: sliders.length,
                  itemBuilder: (context, index) {
                    final slider = sliders[index];
                    final imageUrl = slider['slider_image'];
                    final link = slider['link']; // ✅ Required link field

                    return GestureDetector(
                      onTap: () async {
                        if (link != null && link.toString().isNotEmpty) {
                          final Uri url = Uri.parse(link);
                          if (await canLaunchUrl(url)) {
                            await launchUrl(url, mode: LaunchMode.externalApplication);
                          }
                        }
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: imageUrl == null || imageUrl.isEmpty
                            ? Container(
                                color: Colors.grey[300],
                                child: const Icon(Icons.image_not_supported, size: 50, color: Colors.grey),
                              )
                            : Image.network(
                                'http://192.168.1.70:8000/storage/$imageUrl',
                                fit: BoxFit.cover,
                              ),
                      ),
                    );
                  },
                ),
    );
  }

  Widget _buildWilayaSection() {
    return SizedBox(
      height: 110,
      child: isWilayasLoading
          ? const Center(child: CircularProgressIndicator())
          : wilayas.isEmpty
              ? const Center(child: Text('لا توجد ولايات'))
              : ListView.builder(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  itemCount: wilayas.length,
                  itemBuilder: (context, index) {
                    final wilaya = wilayas[index];
                    final isSelected = _selectedWilayaId == wilaya['id'];

                    return Padding(
                      padding: const EdgeInsets.only(left: 16),
                      child: GestureDetector(
                        onTap: () => _filterVendorsByWilaya(wilaya['id']),
                        child: Column(
                          children: [
                            Container(
                              width: 70,
                              height: 70,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Colors.orange.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(100),
                                border: Border.all(
                                  color: isSelected ? Colors.orange : Colors.transparent,
                                  width: 3,
                                ),
                              ),
                              child: Text(
                                '${wilaya['id'] ?? '---'}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.orange,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            SizedBox(
                              width: 80,
                              child: Text(
                                wilaya['name_ar'] ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }

  Widget _buildCategorySection() {
    return SizedBox(
      height: 110,
      child: isCategoriesLoading
          ? const Center(child: CircularProgressIndicator())
          : categories.isEmpty
              ? const Center(child: Text('لا توجد فئات'))
              : ListView.builder(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    final category = categories[index];
                    final imageUrl = category['image'];
                    final isSelected = _selectedCategoryId == category['id'];

                    return Padding(
                      padding: const EdgeInsets.only(left: 16),
                      child: GestureDetector(
                        onTap: () => _filterVendorsByCategory(category['id']),
                        child: Column(
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: isSelected ? Colors.orange : Colors.transparent,
                                  width: 3,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: ClipOval(
                                child: imageUrl == null || imageUrl.isEmpty
                                    ? Container(
                                        color: Colors.grey[300],
                                        width: 70,
                                        height: 70,
                                        child: const Icon(Icons.category, color: Colors.grey, size: 30),
                                      )
                                    : Image.network(
                                        'http://192.168.1.70:8000/$imageUrl',
                                        width: 70,
                                        height: 70,
                                        fit: BoxFit.cover,
                                      ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            SizedBox(
                              width: 80,
                              child: Text(
                                category['name'] ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }

  Widget _buildVendorsGrid() {
    if (isVendorsLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (filteredVendors.isEmpty) {
      return const Center(
        child: Text('لا توجد متاجر', style: TextStyle(fontSize: 16, color: Colors.grey)),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14,
        mainAxisSpacing: 16,
        childAspectRatio: 0.65,
      ),
      itemCount: filteredVendors.length,
      itemBuilder: (context, index) {
        final vendor = filteredVendors[index];

        final storeName = vendor['store_name'] ?? (vendor['vendor']?['name'] ?? 'غير معروف');
        final storeImage = vendor['image'] ?? vendor['vendor']?['image'];
        final phoneNumber = vendor['phone_number'] ?? vendor['vendor']?['phone_number'] ?? 'غير متوفر';
        final city = vendor['city'] ?? '';
        final wilaya = vendor['wilaya'] ?? '';
        final address = (city.isNotEmpty && wilaya.isNotEmpty)
            ? "$city، $wilaya"
            : (city.isNotEmpty ? city : (wilaya.isNotEmpty ? wilaya : 'غير محدد'));

        return GestureDetector(
          onTap: () => _showVendorModal(context, vendor),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.orange, width: 2.5),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 10, offset: const Offset(0, 4)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  child: storeImage != null && storeImage.isNotEmpty
                      ? Image.network(
                          'http://192.168.1.70:8000/storage/$storeImage',
                          height: 120,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            height: 120,
                            color: Colors.grey[300],
                            child: const Icon(Icons.storefront, size: 40, color: Colors.grey),
                          ),
                        )
                      : Container(
                          height: 120,
                          color: Colors.grey[300],
                          child: const Icon(Icons.storefront, size: 40, color: Colors.grey),
                        ),
                ),

                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          storeName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.orange),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.location_on, size: 16, color: Colors.orange),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(address, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.phone, size: 16, color: Colors.orange),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(phoneNumber, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                            ),
                          ],
                        ),
                        const Spacer(),
                        SizedBox(
                          width: double.infinity,
                          height: 36,
                          child: TextButton(
                            onPressed: () => _showVendorModal(context, vendor),
                            style: TextButton.styleFrom(
                              backgroundColor: Colors.orange,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              padding: EdgeInsets.zero,
                            ),
                            child: const Text('عرض المتجر', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showVendorModal(BuildContext context, dynamic vendor) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VendorProfilePage(vendor: vendor),
      ),
    );
  }

  Widget _buildButton(
    BuildContext context,
    String text,
    IconData? icon, {
    VoidCallback? onPressed,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onPressed,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(20)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, color: Colors.white, size: 18),
                const SizedBox(width: 6),
              ],
              Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
        ),
      ),
    );
  }
}