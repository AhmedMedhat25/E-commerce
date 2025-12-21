import 'package:ecommerce/auth_screen.dart';
import 'package:ecommerce/auth_storage.dart';
import 'package:ecommerce/products_screen.dart';
import 'package:flutter/material.dart';

// Global theme notifier
ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.light);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
          theme: ThemeData(
            primarySwatch: Colors.blue,
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
            brightness: Brightness.light,
            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.blue,
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
          ),
          themeMode: currentMode, // dynamically switches theme
          home: FutureBuilder<bool>(
            // Check if a token is stored locally
            future: AuthStorage.isUserLoggedIn(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                // Show a simple loading screen while checking storage
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }

              final bool isLoggedIn = snapshot.data ?? false;

              // If logged in, show the ProductsScreen. Otherwise, show the AuthScreen.
              return isLoggedIn ? const ProductsScreen() : const AuthScreen();
            },
          ),
        );
      },
    );
  }
}
