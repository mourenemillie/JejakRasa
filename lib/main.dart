import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme.dart';
import 'services/api_service.dart';
import 'viewmodels/login_viewmodel.dart';
import 'viewmodels/profile_viewmodel.dart';
import 'viewmodels/register_viewmodel.dart';
import 'viewmodels/splash_viewmodel.dart';
import 'views/home_screen.dart';
import 'views/login_screen.dart';
import 'views/profile_screen.dart';
import 'views/register_screen.dart';
import 'views/splash_screen.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jejak Rasa',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey, 
        theme: AppTheme.darkGoldTheme,
      initialRoute: '/splash',
      routes: {
        '/splash': (_) => ChangeNotifierProvider(
              create: (_) => SplashViewModel(),
              child: const SplashScreen(),
            ),
        '/login': (_) => ChangeNotifierProvider(
              create: (_) => LoginViewModel(),
              child: const LoginScreen(),
            ),
        '/register': (_) => ChangeNotifierProvider(
              create: (_) => RegisterViewModel(),
              child: const RegisterScreen(),
            ),
        '/home': (_) => const HomeScreen(),
        '/profile': (_) => ChangeNotifierProvider(
              create: (_) => ProfileViewModel(),
              child: const ProfileScreen(),
            ),
      },
    );
  }
}
