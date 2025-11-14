import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../theme/app_colors.dart';
import '../services/product_service.dart';
import '../services/category_service.dart';
import '../services/user_service.dart';
import '../services/store_service.dart';
import '../providers/auth_provider.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';

class AddProductPage extends StatefulWidget {
  const AddProductPage({super.key});

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _userService = UserService();
  // final TextEditingController _cityController = TextEditingController();
  // final TextEditingController _wilayaController = TextEditingController();

  final storeService = StoreService();

  List<Map<String, dynamic>> wilayas = [];
  List<Map<String, dynamic>> communes = [];
  int? selectedWilayaId;
  int? selectedCommuneId;
  String? token;
  String? wilayaName;
  String? communeName;

  //Load user data
  Future<void> _loadUserData() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    setState(() {
      token = authProvider.token;
    });

    if (authProvider.isLoggedIn && token != null) {
      try {
        // Fetch full user data from API
        final userData = await _userService.getCurrentUser(token: token!);

      } catch (e) {
        debugPrint('❌ Error loading user data: $e');
      }
    }
  }

  Future<void> _loadWilayas(String token) async {
    try {
      final data = await storeService.fetchStoreCreationData(token);
      print('✅ Received data: ${data.keys}');
      print('📦 Wilayas count from product page: ${data['wilayas']?.length}');
      setState(() {
        wilayas = List<Map<String, dynamic>>.from(data['wilayas'] ?? []);
      });
    } catch (e) {
      print('Error loading wilayas: $e');
    }
  }

  String _normalizeMapUrl(String raw) {
    raw = raw.trim();

    // Case 1: It's a Google short link — prepend protocol if missing
    if (raw.startsWith('maps.app.goo.gl')) {
      return 'https://$raw';
    }

    // Case 2: It's coordinates only
    if (RegExp(r'^-?\d+\.?\d*,-?\d+\.?\d*$').hasMatch(raw)) {
      return 'https://www.google.com/maps/search/?api=1&query=$raw';
    }

    // Case 3: No protocol but looks like a domain
    if (!raw.startsWith('http')) {
      return 'https://$raw';
    }

    return raw;
  }

  int? _selectedCategoryId;

  List<dynamic> _categories = [];
  bool _isLoadingCategories = true;

  final List<XFile> _images = [];
  final ImagePicker _picker = ImagePicker();

  bool _formChanged = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    loadCategories();
    if (token != null) {
      _loadWilayas(token!);
    }

    _titleController.addListener(() {
      if (_titleController.text.isNotEmpty) {
        final text = _titleController.text;
        final capitalized =
            text[0].toUpperCase() + text.substring(1).toLowerCase();
        if (text != capitalized) {
          _titleController.value = _titleController.value.copyWith(
            text: capitalized,
            selection: TextSelection.collapsed(offset: capitalized.length),
          );
        }
      }
    });

    _descriptionController.addListener(() {
      if (_descriptionController.text.isNotEmpty) {
        final text = _descriptionController.text;
        final capitalized = text[0].toUpperCase() + text.substring(1);
        if (text != capitalized) {
          _descriptionController.value = _descriptionController.value.copyWith(
            text: capitalized,
            selection: TextSelection.collapsed(offset: capitalized.length),
          );
        }
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    // _cityController.dispose();
    // _wilayaController.dispose();
    super.dispose();
  }

  Color get _primaryColor => Theme.of(context).brightness == Brightness.dark
      ? AppColors.darkPrimary
      : AppColors.lightPrimary;

  // ✅ Compress a single image - AGGRESSIVELY
  Future<File> _compressImage(File file) async {
    try {
      final dir = await getTemporaryDirectory();
      final targetPath =
          "${dir.absolute.path}/compressed_${DateTime.now().millisecondsSinceEpoch}.jpg";

      // First compression pass
      var result = await FlutterImageCompress.compressAndGetFile(
        file.absolute.path,
        targetPath,
        quality: 50,
        minWidth: 800,
        minHeight: 800,
        format: CompressFormat.jpeg,
      );

      if (result != null) {
        final compressedFile = File(result.path);
        final compressedSize = await compressedFile.length();

        // If still too large, do a second pass with even lower quality
        if (compressedSize > 900000) {
          // 900KB
          debugPrint('⚠️ First pass too large, doing second compression...');
          final targetPath2 =
              "${dir.absolute.path}/compressed2_${DateTime.now().millisecondsSinceEpoch}.jpg";

          result = await FlutterImageCompress.compressAndGetFile(
            compressedFile.absolute.path,
            targetPath2,
            quality: 35,
            minWidth: 600,
            minHeight: 600,
            format: CompressFormat.jpeg,
          );
        }

        if (result != null) {
          final finalFile = File(result.path);
          final originalSize = await file.length();
          final finalSize = await finalFile.length();

          final reduction = ((1 - (finalSize / originalSize)) * 100)
              .toStringAsFixed(1);
          debugPrint(
            '✅ Compressed: ${(originalSize / 1024).toStringAsFixed(2)}KB -> ${(finalSize / 1024).toStringAsFixed(2)}KB (${reduction}% reduction)',
          );

          return finalFile;
        }
      }
      return file;
    } catch (e) {
      debugPrint('❌ Compression failed: $e');
      return file;
    }
  }

  // ✅ Compress multiple images
  Future<List<File>> _compressImages(List<File> files) async {
    final compressed = <File>[];
    for (int i = 0; i < files.length; i++) {
      final result = await _compressImage(files[i]);
      compressed.add(result);
    }
    return compressed;
  }

  Future<void> _pickImages() async {
    final picked = await _picker.pickMultiImage();
    if (picked.isEmpty) return;
    setState(() => _formChanged = true);
    if (_images.length + picked.length > 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يمكنك إضافة 10 صور فقط كحد أقصى.')),
      );
      return;
    }
    setState(() => _images.addAll(picked.take(10 - _images.length)));
  }

  Future<void> loadCategories() async {
    try {
      final data = await CategoryService().fetchCategories();
      setState(() {
        _categories = data;
        _isLoadingCategories = false;
      });
    } catch (e) {
      setState(() => _isLoadingCategories = false);
      debugPrint('Error loading categories: $e');
    }
  }

  Future<void> loadWilayas() async {
    try {
      // Load wilayas and communes before showing modal
      await _loadWilayas(token!);

      // Close the loading dialog
      if (context.mounted) Navigator.pop(context);
    } catch (e) {
      if (context.mounted) Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('فشل تحميل بيانات الولايات: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _deleteImage(int i) {
    setState(() {
      _images.removeAt(i);
      _formChanged = true;
    });
  }

  Future<void> _changeImage(int i) async {
    final newImg = await _picker.pickImage(source: ImageSource.gallery);
    if (newImg != null) {
      setState(() {
        _images[i] = newImg;
        _formChanged = true;
      });
    }
  }

  Future<bool> _onWillPop() async {
    if (_formChanged ||
        _titleController.text.isNotEmpty ||
        _priceController.text.isNotEmpty ||
        _descriptionController.text.isNotEmpty ||
        _images.isNotEmpty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('تجاهل الإعلان؟'),
          content: const Text("أنت على وشك تجاهل هذا الإعلان."),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('تجاهل', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      );
      return discard ?? false;
    }
    return true;
  }

  // ✅ NEW: Check if user has address before publishing
  Future<void> _checkAddressAndPublish() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    if (!authProvider.isLoggedIn || authProvider.token == null) {
      _showSnackBar('الرجاء تسجيل الدخول أولا');
      return;
    }

    try {
      // ✅ Check if user has address
      final userData = await _userService.getCurrentUser(
        token: authProvider.token!,
      );

      final String? userAddress = userData['address'];

      // ✅ If no address, show modal
      if (userAddress == null || userAddress.isEmpty) {
        _showAddressModal();
      } else {
        // ✅ Has address, proceed to publish
        _publishProduct();
      }
    } catch (e) {
      _showSnackBar('Error: $e');
    }
  }

  // ✅ NEW: Show modal to add address
  void _showAddressModal() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final addressController = TextEditingController();

    // ✅ Pre-populate city and wilaya from AuthProvider if available
    // _cityController.text = authProvider.userCity ?? '';
    // _wilayaController.text = authProvider.userWilaya ?? '';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'إضافة موقع المحل',
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'لنشر منتج، يجب عليك إضافة موقع محلك أولاً.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: addressController,
              decoration: InputDecoration(
                labelText: 'رابط الموقع (خرائط جوجل)',
                hintText: 'https://maps.google.com/?q=36.7538,3.0588',
                prefixIcon: const Icon(Icons.location_on, color: Colors.orange),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.orange, width: 2),
                ),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 10),

            // Wilaya dropdown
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

                  final selectedWilaya = wilayas.firstWhere(
                    (w) => w['id'] == value,
                  );
                  communes = List<Map<String, dynamic>>.from(
                    selectedWilaya['communes'] ?? [],
                  );

                  selectedCommuneId = null; // reset commune
                });
              },
            ),

            const SizedBox(height: 10),

            // Commune dropdown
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
              },
            ),
            const SizedBox(height: 10),
            const SizedBox(height: 10),
            Text(
              'نصيحة: افتح خرائط جوجل، اضغط مطولاً على موقعك، وانسخ الرابط',
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey[600],
                fontStyle: FontStyle.italic,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            onPressed: () async {
              final address = addressController.text.trim();
              if (address.isEmpty) {
                _showSnackBar('الرجاء إدخال موقع محلك');
                return;
              }

              final authProvider = Provider.of<AuthProvider>(
                context,
                listen: false,
              );

              try {
                // Show loading
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) => const Center(
                    child: CircularProgressIndicator(color: Colors.orange),
                  ),
                );

                // get the selected wilaya and city
                final selectedWilaya = wilayas.firstWhere(
                  (w) => w['id'] == selectedWilayaId,
                  orElse: () => <String, dynamic>{},
                );

                final selectedCommune = communes.firstWhere(
                  (c) => c['id'] == selectedCommuneId,
                  orElse: () => <String, dynamic>{},
                );
                // 🟢 Get wilaya and commune names
                wilayaName = selectedWilaya.isNotEmpty
                    ? selectedWilaya['name_ar']
                    : null;
                communeName = selectedCommune.isNotEmpty
                    ? selectedCommune['name_ar']
                    : null;

                // ✅ Fetch user data
                final userData = await _userService.getCurrentUser(
                  token: authProvider.token!,
                );
                final existingEmail =
                    userData['email'] ?? userData['data']?['email'];
                final existingPhone =
                    userData['phone_number'] ??
                    userData['data']?['phone_number'];

                // ✅ Save address + city + wilaya
                await _userService.updateUserProfile(
                  userId: authProvider.userId!,
                  token: authProvider.token!,
                  name: authProvider.userName ?? '',
                  email: existingEmail ?? '',
                  phoneNumber: existingPhone ?? '',
                  address: _normalizeMapUrl(address),
                  // city: _cityController.text.trim().isNotEmpty
                  //     ? _cityController.text.trim()
                  //     : null,
                  // wilaya: _wilayaController.text.trim().isNotEmpty
                  //     ? _wilayaController.text.trim()
                  //     : null,
                  wilaya: wilayaName, // ✅ pass wilaya name
                  city: communeName, // ✅ pass commune name
                  wilaya_id: selectedWilayaId, // ✅ actual wilaya ID
                  city_id: selectedCommuneId, // ✅ actual commune ID
                );

                // ✅ Update AuthProvider with city and wilaya
                // await authProvider.updateCityAndWilaya(
                //   _cityController.text.trim().isNotEmpty
                //       ? _cityController.text.trim()
                //       : null,
                //   _wilayaController.text.trim().isNotEmpty
                //       ? _wilayaController.text.trim()
                //       : null,
                // );

                if (!mounted) return;
                Navigator.pop(context); // Close loading
                Navigator.pop(context); // Close modal
                _showSnackBar('تم حفظ موقع المحل!');
                _publishProduct();
              } catch (e) {
                if (!mounted) return;
                Navigator.pop(context); // Close loading
                _showSnackBar('فشل الحفظ: $e');
              }
            },
            child: const Text('حفظ', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _publishProduct() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.red,
          content: Text('الرجاء تعبئة جميع الحقول المطلوبة قبل النشر.'),
        ),
      );
      return;
    }

    if (_images.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('الرجاء إضافة صورة واحدة للمنتج على الأقل.'),
        ),
      );
      return;
    }

    try {
      if (authProvider.token == null) {
        throw Exception('لا يوجد رمز مميز (المستخدم لم يسجل الدخول)');
      }
      if (authProvider.userId == null) {
        throw Exception('لا يوجد معرف مستخدم');
      }

      //loading dialog
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              const Text('جاري النشر'),
            ],
          ),
        ),
      );

      final productService = ProductService();
      int storeId;

      try {
        final stores = await productService.getUserStores(
          token: authProvider.token!,
          userId: int.tryParse(authProvider.userId!.toString()) ?? 0,
        );

        if (stores.isEmpty) {
          String? phoneNumber;
          try {
            final userData = await UserService().getCurrentUser(
              token: authProvider.token!,
            );
            phoneNumber = _extractPhoneNumber(userData);
          } catch (userErr) {
            if (mounted) Navigator.pop(context);
            debugPrint('❌ فشل تحميل ملف تعريف المستخدم: $userErr');
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '❌ تعذر تحميل تفاصيل ملفك الشخصي. يرجى المحاولة مرة أخرى.\n$userErr',
                ),
              ),
            );
            return;
          }

          if (phoneNumber == null || phoneNumber.trim().isEmpty) {
            if (mounted) Navigator.pop(context);
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'الرجاء إضافة رقم هاتف إلى ملفك الشخصي قبل النشر.',
                ),
              ),
            );
            return;
          }

          // ✅ Insert this block exactly here:
          final created = await productService.createStore(
            token: authProvider.token!,
            name: "${authProvider.userName}متجر ",
            userId: int.tryParse(authProvider.userId!.toString()) ?? 0,
            categoryId: _selectedCategoryId ?? 1,
            phoneNumber: phoneNumber.trim(),
            // city: _cityController.text.trim().isNotEmpty
            //     ? _cityController.text.trim()
            //     : null,
            // wilaya: _wilayaController.text.trim().isNotEmpty
            //     ? _wilayaController.text.trim()
            //     : null,
            wilaya: wilayaName, // ✅ pass wilaya name
            city: communeName, // ✅ pass commune name
          );

          storeId =
              (created['id'] as int?) ??
              (created['store']?['id'] as int?) ??
              (created['data']?['id'] as int?) ??
              (await productService.getUserStores(
                    token: authProvider.token!,
                    userId: int.tryParse(authProvider.userId!.toString()) ?? 0,
                  )).first['id']
                  as int;
        } else {
          storeId = stores.first['id'] as int;
        }
      } catch (e) {
        if (mounted) Navigator.pop(context);
        debugPrint('❌ فشلت خطوة المتجر: $e');
        return;
      }

      // ✅ Compress images before sending
      final files = _images.map((x) => File(x.path)).toList();
      debugPrint('ضغط ${files.length} من الصور...');
      final compressedFiles = await _compressImages(files);
      debugPrint('اكتمل الضغط. جاري الرفع...');

      final response = await productService.createProduct(
        token: authProvider.token!,
        storeId: storeId,
        title: _titleController.text.trim(),
        price: _priceController.text.trim(),
        status: 'active',
        trackQty: 'yes',
        images: compressedFiles,
        categoryId: _selectedCategoryId != null
            ? _selectedCategoryId.toString()
            : null,
        description: _descriptionController.text,
      );

      // ✅ Upgrade user to vendor if client
      if (authProvider.userType == 'client') {
        await UserService().updateUserTypeToVendor(token: authProvider.token!);
        await authProvider.updateUserType('vendor');
      }

      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('✅ تم نشر المنتج بنجاح!')));
        debugPrint('✅ Product response: $response');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) Navigator.pop(context);
      debugPrint('❌ فشل النشر: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('❌ فشل نشر المنتج:\n$e')));
    }
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authProvider = Provider.of<AuthProvider>(context);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: WillPopScope(
        onWillPop: _onWillPop,
        child: Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            title: const Align(
              alignment: Alignment.centerRight,
              child: Text('إضافة منتج جديد'),
            ),
            actions: [
              TextButton(
                onPressed:
                    _checkAddressAndPublish, // ✅ CHANGED: Check address first
                child: Text(
                  'نشر',
                  style: TextStyle(
                    color: _primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              onChanged: () => setState(() => _formChanged = true),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundImage:
                            authProvider.userImage != null &&
                                authProvider.userImage!.isNotEmpty
                            ? NetworkImage(
                                'http://192.168.1.70:8000/storage/${authProvider.userImage}',
                              )
                            : null,
                        backgroundColor: Colors.grey[300],
                        child:
                            authProvider.userImage == null ||
                                authProvider.userImage!.isEmpty
                            ? const Icon(Icons.person, color: Colors.white)
                            : null,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        authProvider.userName ?? 'المستخدم',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Photos section
                  Center(
                    child: GestureDetector(
                      onTap: _pickImages,
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 40,
                            backgroundColor: theme.dividerColor.withOpacity(
                              0.3,
                            ),
                            child: const Icon(
                              Icons.add,
                              size: 30,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'إضافة صور',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'الصور: ${_images.length}/10. اختر الصورة الرئيسية للمنتج أولاً',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (_images.isNotEmpty)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: List.generate(_images.length, (i) {
                        return Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.file(
                                File(_images[i].path),
                                width: 100,
                                height: 100,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: _circleButton(
                                icon: Icons.close,
                                onTap: () => _deleteImage(i),
                              ),
                            ),
                            Positioned(
                              bottom: 4,
                              right: 4,
                              child: _circleButton(
                                icon: Icons.edit,
                                onTap: () => _changeImage(i),
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                  const SizedBox(height: 24),

                  _buildTextField(
                    'العنوان',
                    controller: _titleController,
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'العنوان مطلوب' : null,
                  ),
                  _buildTextField(
                    'السعر',
                    controller: _priceController,
                    keyboardType: TextInputType.number,
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'السعر مطلوب' : null,
                  ),
                  _isLoadingCategories
                      ? const Center(child: CircularProgressIndicator())
                      : _buildCategoryDropdown(),

                  _buildTextField(
                    'الوصف',
                    maxLines: 3,
                    optional: true,
                    controller: _descriptionController,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
    String label, {
    int maxLines = 1,
    bool optional = false,
    TextEditingController? controller,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        validator: validator,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurface,
        ),
        decoration: InputDecoration(
          hintText: label,
          hintStyle: theme.textTheme.bodyMedium?.copyWith(
            color: theme.hintColor,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          filled: true,
          fillColor: theme.colorScheme.surface,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: _primaryColor.withOpacity(0.6)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: _primaryColor, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Colors.red),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Colors.red, width: 2),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    final theme = Theme.of(context);
    final items = _categories
        .map<DropdownMenuItem<int>?>((category) {
          final rawId = category['id'];
          final id = rawId is int ? rawId : int.tryParse(rawId.toString());
          if (id == null) return null;
          return DropdownMenuItem<int>(
            value: id,
            child: Text(
              category['name']?.toString() ?? 'فئة غير مسماة',
              style: TextStyle(color: theme.colorScheme.onSurface),
            ),
          );
        })
        .whereType<DropdownMenuItem<int>>()
        .toList();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<int>(
        value: _selectedCategoryId,
        validator: (value) => value == null ? 'الفئة مطلوبة' : null,
        dropdownColor: theme.colorScheme.surface,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurface,
        ),
        decoration: InputDecoration(
          hintText: 'الفئة',
          hintStyle: theme.textTheme.bodyMedium?.copyWith(
            color: theme.hintColor,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          filled: true,
          fillColor: theme.colorScheme.surface,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: _primaryColor.withOpacity(0.6)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: _primaryColor, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Colors.red),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Colors.red, width: 2),
          ),
        ),
        iconEnabledColor: _primaryColor,
        items: items,
        onChanged: (value) => setState(() {
          _selectedCategoryId = value;
          _formChanged = true;
        }),
      ),
    );
  }

  String? _extractPhoneNumber(dynamic raw) {
    final root = _normalizeMap(raw);
    if (root == null) return null;
    final candidates = [
      root,
      _normalizeMap(root['user']),
      _normalizeMap(root['data']),
      _normalizeMap(root['profile']),
    ].whereType<Map<String, dynamic>>();

    for (final map in candidates) {
      final value =
          map['phone_number'] ??
          map['phone'] ??
          map['mobile'] ??
          map['phoneNumber'];
      if (value != null) {
        final phone = value.toString().trim();
        if (phone.isNotEmpty) return phone;
      }
    }
    return null;
  }

  Map<String, dynamic>? _normalizeMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return Map<String, dynamic>.from(value as Map<dynamic, dynamic>);
    }
    return null;
  }

  Widget _circleButton({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: CircleAvatar(
        radius: 14,
        backgroundColor: Colors.black54,
        child: Icon(icon, size: 14, color: Colors.white),
      ),
    );
  }
}
