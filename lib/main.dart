import 'package:ecommerce/app_theme.dart';
import 'package:ecommerce/auth_screen.dart';
import 'package:ecommerce/auth_storage.dart';
import 'package:ecommerce/products_screen.dart';
import 'package:flutter/material.dart';

// Global theme notifier
ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.light);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load persisted theme preference
  final isDark = await AuthStorage.getThemeIsDark();
  themeNotifier.value = isDark ? ThemeMode.dark : ThemeMode.light;

  runApp(const EcommerceApp());
}

class EcommerceApp extends StatelessWidget {
  const EcommerceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, currentMode, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'E-commerce App',
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: currentMode,
          home: FutureBuilder<bool>(
            future: AuthStorage.isUserLoggedIn(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              final bool isLoggedIn = snapshot.data ?? false;
              return isLoggedIn ? const ProductsScreen() : const AuthScreen();
            },
          ),
        );
      },
    );
  }
}
