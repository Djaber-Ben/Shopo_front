import 'dart:ui';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import '../widgets/menu.dart';
import '../services/user_service.dart';
import '../services/store_service.dart';
import '../providers/auth_provider.dart';
import 'product_details_page.dart';
import '../services/product_service.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final UserService _userService = UserService();
  final ImagePicker _picker = ImagePicker();
  final ProductService _productService = ProductService();
  bool isLoadingProducts = false;

  String? token;
  int? userId;
  bool isLoggedIn = false;
  String? userProfileImage;
  bool _isLoading = true;

  // ✅ Store user data
  String? userEmail;
  String? userPhone;
  String? userAddress;
  // String? userCity;
  // String? userWilaya;

  // ✅ Vendor product list
  List<dynamic> vendorProducts = [];
  bool isProductsLoading = false;

  // Controllers
  final _registerFormKey = GlobalKey<FormState>();
  final _loginFormKey = GlobalKey<FormState>();
  final _editProfileFormKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _loginEmailController = TextEditingController();
  final _loginPasswordController = TextEditingController();
  final _editNameController = TextEditingController();
  final _editEmailController = TextEditingController();
  final _editPhoneController = TextEditingController();
  final _editAddressController = TextEditingController();
  // final _editCityController = TextEditingController();
  // final _editWilayaController = TextEditingController();

  final storeService = StoreService();

  List<Map<String, dynamic>> wilayas = [];
  List<Map<String, dynamic>> communes = [];
  int? selectedWilayaId;
  int? selectedCommuneId;

  Future<void> _loadWilayas(String token) async {
    try {
      final data = await storeService.fetchStoreCreationData(token);
      print('✅ Received data: ${data.keys}');
      print('📦 Wilayas count: ${data['wilayas']?.length}');
      setState(() {
        wilayas = List<Map<String, dynamic>>.from(data['wilayas'] ?? []);
      });
    } catch (e) {
      print('Error loading wilayas: $e');
    }
  }

  //Load user data
  Future<void> _loadUserData() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    setState(() {
      isLoggedIn = authProvider.isLoggedIn;
      token = authProvider.token;
      userId = authProvider.userId;
      _nameController.text = authProvider.userName ?? 'المستخدم';
      userProfileImage = authProvider.userImage;
      // userCity = authProvider.userCity;
      // userWilaya = authProvider.userWilaya;
    });

    if (authProvider.isLoggedIn && token != null) {
      try {
        // Fetch full user data from API
        final userData = await _userService.getCurrentUser(token: token!);

        setState(() {
          userEmail = userData['email'];
          userPhone = userData['phone_number'];
          userAddress = userData['address'];
          // userCity = userData['city'];
          // userWilaya = userData['wilaya'];
          _isLoading = false;
        });

        await _loadVendorProducts();
      } catch (e) {
        debugPrint('❌ Error loading user data: $e');
        setState(() => _isLoading = false);
      }
    } else {
      setState(() => _isLoading = false);
    }
  }

  File? _selectedImage;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    if (token != null) {
      _loadWilayas(token!);
    }
  }


  /// Fetch vendor products
  Future<void> _loadVendorProducts() async {
    if (userId == null) return;
    setState(() => isLoadingProducts = true);

    try {
      // Get all stores owned by this user
      final stores = await _productService.getUserStores(
        token: token!,
        userId: userId!,
      );

      if (stores.isNotEmpty) {
        // ✅ Get the first store ID
        final storeId = stores.first['id'];

        // ✅ Fetch all products that belong to that store
        final products = await _productService.fetchProductsByStore(storeId);

        setState(() {
          vendorProducts = products;
          isLoadingProducts = false;
        });
      } else {
        // ✅ No stores = no products
        setState(() => isLoadingProducts = false);
      }
    } catch (e) {
      debugPrint('❌ Error loading vendor products: $e');
      setState(() => isLoadingProducts = false);
    }
  }

  /// ✅ Delete product
  Future<void> _deleteProduct(int productId, int index) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _productService.deleteProduct(productId: productId, token: token!);

      setState(() {
        vendorProducts.removeAt(index);
      });

      messenger.showSnackBar(
        const SnackBar(
          content: Text('✅ تم حذف المنتج بنجاح'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('❌ فشل الحذف: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    //  Auto refresh when login/logout changes
    if (authProvider.isLoggedIn != isLoggedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        setState(() {
          isLoggedIn = authProvider.isLoggedIn;
          token = authProvider.token;
          userId = authProvider.userId;
          _nameController.text = authProvider.userName ?? '';
          userProfileImage = authProvider.userImage;
          if (isLoggedIn) {
            _loadUserData();
          } else {
            vendorProducts = [];
            _selectedImage = null;
            userEmail = null;
            userPhone = null;
            userAddress = null;
            // userCity = null;
            // userWilaya = null;
          }
        });
      });
    }

    return Scaffold(
      key: _scaffoldKey,
      drawer: const Menu(),
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Align(
              alignment: Alignment.topRight,
              child: IconButton(
                onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                icon: const Icon(Icons.menu, color: Colors.orange, size: 30),
              ),
            ),
          ),

          //  Main content
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.orange),
                  )
                : (isLoggedIn
                      ? _buildLoggedInContent(context)
                      : _buildLoggedOut(context)),
          ),
        ],
      ),
    );
  }

  /// =======================
  /// LOGGED IN VIEW
  /// =======================
  Widget _buildLoggedInContent(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          Transform.translate(
            offset: const Offset(0, -40),
            child: Column(
              children: [
                // Profile Picture + Camera Button
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    CircleAvatar(
                      radius: 60,
                      backgroundColor: Colors.grey[300],
                      backgroundImage: _selectedImage != null
                          ? FileImage(_selectedImage!)
                          : (userProfileImage != null
                                    ? NetworkImage(
                                        'http://192.168.1.70:8000/storage/$userProfileImage',
                                      )
                                    : null)
                                as ImageProvider?,
                      child: _selectedImage == null && userProfileImage == null
                          ? const Icon(
                              Icons.person,
                              size: 60,
                              color: Colors.grey,
                            )
                          : null,
                    ),
                    Positioned(
                      bottom: 4,
                      right: 4,
                      child: GestureDetector(
                        onTap: _pickProfileImage,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Colors.orange,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  _nameController.text.isNotEmpty
                      ? _nameController.text
                      : 'المستخدم',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () async {
                    // Show loading indicator
                    showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) =>
                          const Center(child: CircularProgressIndicator()),
                    );

                    try {
                      // Load wilayas and communes before showing modal
                      await _loadWilayas(token!);

                      // Close the loading dialog
                      if (context.mounted) Navigator.pop(context);

                      // Now show the profile edit modal with data ready
                      _showEditProfileModal(context);
                    } catch (e) {
                      if (context.mounted) Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('فشل تحميل بيانات الولايات: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.edit),
                  label: const Text('تعديل الملف الشخصي'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),

          // 🟠 Vendor Products Section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10),
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                'منتجاتي',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.orange,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),

          if (isLoadingProducts)
            Padding(
              padding: const EdgeInsets.all(40.0),
              child: SizedBox(
                width: 60,
                height: 60,
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.orange),
                  strokeWidth: 4,
                ),
              ),
            )
          else if (vendorProducts.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20.0),
                child: Text(
                  'لا توجد منتجات حتى الآن',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                  textDirection: TextDirection.rtl,
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.75,
                ),
                itemCount: vendorProducts.length,
                itemBuilder: (context, index) {
                  final product = vendorProducts[index];
                  final image = product['image'];
                  final title = product['title'] ?? 'بدون اسم';
                  final price = product['price']?.toString() ?? '0';
                  final productId = product['id'];

                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              ProductDetailsPage(product: product),
                        ),
                      );
                    },
                    child: Stack(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: image != null && image.isNotEmpty
                                      ? Image.network(
                                          'http://192.168.1.70:8000/storage/$image',
                                          width: double.infinity,
                                          fit: BoxFit.cover,
                                        )
                                      : Container(
                                          color: Colors.grey[200],
                                          child: const Icon(
                                            Icons.image,
                                            size: 40,
                                            color: Colors.grey,
                                          ),
                                        ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                    textDirection: TextDirection.rtl,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8.0,
                                  ),
                                  child: Text(
                                    '$price د.ج',
                                    style: const TextStyle(
                                      color: Colors.orange,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: GestureDetector(
                            onTap: () {
                              showDialog(
                                context: context,
                                builder: (_) => AlertDialog(
                                  title: const Text(
                                    'حذف المنتج',
                                    textDirection: TextDirection.rtl,
                                  ),
                                  content: const Text(
                                    'هل أنت متأكد من حذف هذا المنتج؟',
                                    textDirection: TextDirection.rtl,
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text('إلغاء'),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        Navigator.pop(context);
                                        _deleteProduct(productId, index);
                                      },
                                      child: const Text(
                                        'حذف',
                                        style: TextStyle(color: Colors.red),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.delete,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  /// =======================
  /// LOGGED OUT VIEW
  /// =======================
  Widget _buildLoggedOut(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 80),
            Text(
              'أهلاً بك في Shopo!',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
            ),
            const SizedBox(height: 16),
            Text(
              'قم بتسجيل الدخول أو إنشاء حساب لعرض ملفك الشخصي وإدارة متجرك.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: () => _showRegisterModal(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                padding: const EdgeInsets.symmetric(
                  horizontal: 40,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
              child: const Text(
                'إنشاء حساب',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => _showLoginModal(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                side: const BorderSide(color: Colors.orange, width: 2),
                padding: const EdgeInsets.symmetric(
                  horizontal: 40,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
              child: const Text(
                'تسجيل الدخول',
                style: TextStyle(
                  color: Colors.orange,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// =======================
  /// REGISTER MODAL
  /// =======================
  void _showRegisterModal(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _blurredDialog(
        child: Form(
          key: _registerFormKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'إنشاء حساب',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange,
                ),
              ),
              const SizedBox(height: 20),
              _buildInput('الاسم', _nameController),
              _buildInput('البريد الإلكتروني', _emailController),
              _buildInput('رقم الهاتف', _phoneController),
              _buildInput('كلمة المرور', _passwordController, isPassword: true),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () async {
                  if (_registerFormKey.currentState!.validate()) {
                    try {
                      final res = await _userService.registerUser(
                        name: _nameController.text.trim(),
                        email: _emailController.text.trim(),
                        phoneNumber: _phoneController.text.trim(),
                        password: _passwordController.text.trim(),
                      );

                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('✅ تم إنشاء الحساب بنجاح!'),
                        ),
                      );
                      Navigator.pop(context);
                      _showLoginModal(context);
                    } catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text('خطأ: $e')));
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 60,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child: const Text(
                  'تسجيل',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'إلغاء',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// =======================
  /// LOGIN MODAL
  /// =======================
  void _showLoginModal(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _blurredDialog(
        child: Form(
          key: _loginFormKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'تسجيل الدخول',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange,
                ),
              ),
              const SizedBox(height: 20),
              _buildInput('البريد الإلكتروني', _loginEmailController),
              _buildInput(
                'كلمة المرور',
                _loginPasswordController,
                isPassword: true,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () async {
                  if (_loginFormKey.currentState!.validate()) {
                    try {
                      final res = await _userService.loginUser(
                        email: _loginEmailController.text.trim(),
                        password: _loginPasswordController.text.trim(),
                      );

                      if (!mounted) return;
                      final authProvider = Provider.of<AuthProvider>(
                        context,
                        listen: false,
                      );
                      await authProvider.login(
                        token: res['token'],
                        userId: res['user']['id'],
                        userName: res['user']['name'] ?? 'المستخدم',
                        userImage: res['user']['image'],
                        userType: res['user']['user_type'],
                        city: res['user']['city'],
                        wilaya: res['user']['wilaya'],
                      );

                      setState(() {
                        token = res['token'];
                        userId = res['user']['id'];
                        _nameController.text =
                            res['user']['name'] ?? 'المستخدم';
                        userProfileImage = res['user']['image'];
                        userEmail = res['user']['email'];
                        userPhone = res['user']['phone_number'];
                        userAddress = res['user']['address'];
                        // userCity = res['user']['city'];
                        // userWilaya = res['user']['wilaya'];
                        isLoggedIn = true;
                      });

                      Navigator.pop(context);

                      await _loadVendorProducts();
                      if (!mounted) return;
                      setState(() {});

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('✅ تم تسجيل الدخول بنجاح!'),
                        ),
                      );
                    } catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('فشل تسجيل الدخول: $e')),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 60,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child: const Text(
                  'دخول',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'إلغاء',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // EDIT PROFILE MODAL
  void _showEditProfileModal(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    _editNameController.text = _nameController.text;
    _editEmailController.text = userEmail ?? '';
    _editPhoneController.text = userPhone ?? '';
    _editAddressController.text = userAddress ?? '';

    // _editCityController.text = userCity ?? authProvider.userCity ?? '';
    // _editWilayaController.text = userWilaya ?? authProvider.userWilaya ?? '';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _blurredDialog(
        child: Form(
          key: _editProfileFormKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'تعديل الملف الشخصي',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange,
                ),
                textDirection: TextDirection.rtl,
              ),
              const SizedBox(height: 20),
              _buildInput('الاسم', _editNameController),
              _buildInput('البريد الإلكتروني', _editEmailController),
              _buildInput('رقم الهاتف', _editPhoneController),
              _buildInput(
                'العنوان (رابط الموقع)',
                _editAddressController,
                isRequired: false,
              ),
              // Wilaya Dropdown
              DropdownButtonFormField<int>(
                value: selectedWilayaId,
                decoration: const InputDecoration(labelText: 'الولاية'),
                items: wilayas.map<DropdownMenuItem<int>>((wilaya) {
                  final name = wilaya['name_ar'] ?? wilaya['name_en'] ?? '???';
                  return DropdownMenuItem<int>(
                    value: wilaya['id'],
                    child: Text(name),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    selectedWilayaId = value;
                    final selectedWilaya = wilayas.firstWhere((w) => w['id'] == value);
                    communes = List<Map<String, dynamic>>.from(selectedWilaya['communes'] ?? []);
                    selectedCommuneId = null; // reset
                  });
                }
              ),

              // Commune Dropdown
              DropdownButtonFormField<int>(
                value: selectedCommuneId,
                decoration: const InputDecoration(labelText: 'البلدية'),
                items: communes.map<DropdownMenuItem<int>>((commune) {
                  final name = commune['name_ar'] ?? commune['name_en'] ?? '???';
                  return DropdownMenuItem<int>(
                    value: commune['id'],
                    child: Text(name),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    selectedCommuneId = value;
                  });
                }
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () async {
                  if (_editProfileFormKey.currentState!.validate()) {
                    try {
                      final selectedWilaya = wilayas.firstWhere(
                        (w) => w['id'] == selectedWilayaId,
                        orElse: () => <String, dynamic>{},
                      );

                      final selectedCommune = communes.firstWhere(
                        (c) => c['id'] == selectedCommuneId,
                        orElse: () => <String, dynamic>{},
                      );
                      // 🟢 Get wilaya and commune names
                      final wilayaName = selectedWilaya.isNotEmpty ? selectedWilaya['name_ar'] : null;
                      final communeName = selectedCommune.isNotEmpty ? selectedCommune['name_ar'] : null;

                      // Update user profile via API
                      await _userService.updateUserProfile(
                        userId: userId!,
                        token: token!,
                        name: _editNameController.text.trim(),
                        email: _editEmailController.text.trim(),
                        phoneNumber: _editPhoneController.text.trim(),
                        address: _editAddressController.text.trim().isNotEmpty
                            ? _editAddressController.text.trim()
                            : null,
                        wilaya: wilayaName,     // ✅ pass wilaya name
                        city: communeName,      // ✅ pass commune name
                        wilaya_id: selectedWilayaId, // ✅ actual wilaya ID
                        city_id: selectedCommuneId,  // ✅ actual commune ID
                      );

                      if (!mounted) return;

                      final authProvider = Provider.of<AuthProvider>(
                        context,
                        listen: false,
                      );
                      await authProvider.updateUserData(
                        name: _editNameController.text.trim(),
                        // city: _editCityController.text.trim().isNotEmpty
                        //     ? _editCityController.text.trim()
                        //     : null,
                        // wilaya: _editWilayaController.text.trim().isNotEmpty
                        //     ? _editWilayaController.text.trim()
                        //     : null,
                        image: userProfileImage,
                      );

                      // ✅ Update local state
                      setState(() {
                        _nameController.text = _editNameController.text;
                        userEmail = _editEmailController.text;
                        userPhone = _editPhoneController.text;
                        userAddress = _editAddressController.text.isNotEmpty
                            ? _editAddressController.text
                            : null;
                        // userCity = _editCityController.text.isNotEmpty
                        //     ? _editCityController.text
                        //     : null;
                        // userWilaya = _editWilayaController.text.isNotEmpty
                        //     ? _editWilayaController.text
                        //     : null;
                      });

                      Navigator.pop(context, true);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('✅ تم تحديث الملف الشخصي بنجاح!'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    } catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('خطأ: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 60,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child: const Text(
                  'حفظ التغييرات',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'إلغاء',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// =======================
  /// SHARED INPUT BUILDER - ✅ UPDATED
  /// =======================
  Widget _buildInput(
    String label,
    TextEditingController controller, {
    bool isPassword = false,
    bool isRequired = true, // ✅ NEW
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword,
        textDirection: TextDirection.rtl,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.orange),
          focusedBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: Colors.orange, width: 2),
            borderRadius: BorderRadius.circular(20),
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: Colors.orange, width: 1.5),
            borderRadius: BorderRadius.circular(20),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
        validator: isRequired
            ? (v) => (v == null || v.isEmpty) ? 'هذا الحقل مطلوب' : null
            : null,
      ),
    );
  }

  /// =======================
  /// BLURRED DIALOG WRAPPER
  /// =======================
  Widget _blurredDialog({required Widget child}) {
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.orange, width: 2),
          ),
          child: SingleChildScrollView(child: child),
        ),
      ),
    );
  }

  Future<void> _pickProfileImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    setState(() => _selectedImage = File(picked.path));
    await _uploadProfileImage();
  }

  Future<void> _uploadProfileImage() async {
    final messenger = ScaffoldMessenger.of(context);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    try {
      if (_selectedImage == null || token == null || userId == null) return;

      var request = http.MultipartRequest(
        'POST',
        Uri.parse('http://192.168.1.70:8000/api/user/$userId'),
      );
      request.headers['Authorization'] = 'Bearer $token';
      request.headers['Accept'] = 'application/json';
      request.fields['_method'] = 'PUT';

      var multipartFile = await http.MultipartFile.fromPath(
        'image',
        _selectedImage!.path,
      );
      request.files.add(multipartFile);

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        final newImage = responseData['user']['image'];
        await authProvider.updateProfileImage(newImage);
        setState(() => userProfileImage = newImage);
        messenger.showSnackBar(
          const SnackBar(
            content: Text('✅ تم تحديث صورة الملف الشخصي!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text('❌ فشل التحميل: ${response.body}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('خطأ: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _loginEmailController.dispose();
    _loginPasswordController.dispose();
    _editNameController.dispose();
    _editEmailController.dispose();
    _editPhoneController.dispose();
    _editAddressController.dispose();
    // _editCityController.dispose();
    // _editWilayaController.dispose();
    super.dispose();
  }
}
