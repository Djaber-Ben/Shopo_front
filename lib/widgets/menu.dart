import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../providers/auth_provider.dart';
import '../screens/subscription_page.dart';

class Menu extends StatelessWidget {
  const Menu({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final isDark = themeProvider.isDarkMode;

    return Directionality(
      textDirection: TextDirection.rtl, // ✅ Arabic layout
      child: Drawer(
        backgroundColor: isDark
            ? const Color(0xFF1E1E1E)
            : const Color(0xFFFDFDFD),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(30),
            bottomLeft: Radius.circular(30),
          ),
        ),
        child: Column(
          children: [
            // 🟢 Modern Header
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.orange.shade400, Colors.deepOrangeAccent],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(30),
                ),
              ),
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 25,
                bottom: 25,
              ),
              child: Column(
                children: [
                  // Profile Avatar with shadow
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: CircleAvatar(
                      radius: 45,
                      backgroundColor: Colors.white,
                      backgroundImage:
                          authProvider.isLoggedIn &&
                              authProvider.userImage != null
                          ? NetworkImage(
                              'http://192.168.100.20:8000/storage/${authProvider.userImage}',
                            )
                          : null,
                      child:
                          authProvider.isLoggedIn &&
                              authProvider.userImage != null
                          ? null
                          : const Icon(
                              Icons.person,
                              size: 55,
                              color: Colors.orange,
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    authProvider.isLoggedIn
                        ? (authProvider.userName ?? 'المستخدم')
                        : 'SHOPO',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    authProvider.isLoggedIn ? 'مرحباً بك 👋' : 'زائر',
                    style: const TextStyle(color: Colors.white70, fontSize: 15),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // 🟠 Menu Items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                children: [
                  // 🌗 Dark Mode Toggle
                  _menuTile(
                    icon: themeProvider.isDarkMode
                        ? Icons.light_mode
                        : Icons.dark_mode,
                    label: 'الوضع الداكن',
                    color: Colors.orange,
                    trailing: Switch(
                      value: themeProvider.isDarkMode,
                      onChanged: (value) => themeProvider.toggleTheme(),
                      activeColor: Colors.orange,
                    ),
                  ),

                  // 🪙 Subscription Page
                  _menuTile(
                    icon: Icons.credit_card_rounded,
                    label: 'الاشتراك',
                    color: Colors.orange,
                    onTap: () {
                      Navigator.pop(context); // close drawer
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SubscriptionPage(),
                        ),
                      );
                    },
                  ),

                  // ℹ️ About App
                  _menuTile(
                    icon: Icons.info_outline,
                    label: 'حول التطبيق',
                    color: Colors.orange,
                    onTap: () {
                      Navigator.pop(context);
                    },
                  ),

                  // 🧰 Support
                  _menuTile(
                    icon: Icons.support_agent,
                    label: 'المساعدة والدعم',
                    color: Colors.orange,
                    onTap: () {
                      Navigator.pop(context);
                    },
                  ),
                ],
              ),
            ),

            const Divider(thickness: 0.7, height: 1),

            // 🔴 Login or Logout Button
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 12,
              ),
              child: authProvider.isLoggedIn
                  ? _menuTile(
                      icon: Icons.logout,
                      label: 'تسجيل الخروج',
                      color: Colors.red,
                      onTap: () async {
                        await authProvider.logout();
                        if (!context.mounted) return;
                        Navigator.pop(context);
                      },
                    )
                  : _menuTile(
                      icon: Icons.login,
                      label: 'تسجيل الدخول',
                      color: Colors.orange,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/profile');
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // 🧱 Menu Tile Builder
  Widget _menuTile({
    required IconData icon,
    required String label,
    required Color color,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(15),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(10),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (trailing != null) trailing,
          ],
        ),
      ),
    );
  }
}
