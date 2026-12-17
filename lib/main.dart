import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'theme.dart';
import 'config/app_config.dart';
import 'services/api_service.dart';
import 'viewmodels/categories_viewmodel.dart';
import 'viewmodels/cart_viewmodel.dart';
import 'viewmodels/home_viewmodel.dart';
import 'viewmodels/login_viewmodel.dart';
import 'viewmodels/admin_viewmodel.dart';
import 'viewmodels/notification_viewmodel.dart';
import 'viewmodels/profile_viewmodel.dart';
import 'viewmodels/register_viewmodel.dart';
import 'viewmodels/search_viewmodel.dart';
import 'viewmodels/splash_viewmodel.dart';
import 'views/categories_screen.dart';
import 'views/home_screen.dart';
import 'views/login_screen.dart';
import 'views/profile_screen.dart';
import 'views/admin_screen.dart';
import 'views/register_screen.dart';
import 'views/search_screen.dart';
import 'views/splash_screen.dart';
import 'services/push_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PushNotificationService.instance.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CartViewModel()),
        ChangeNotifierProvider(create: (_) => NotificationViewModel()..load()),
      ],
      child: MaterialApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        navigatorKey: navigatorKey,
        theme: AppTheme.pastelTheme,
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
          '/home': (_) => ChangeNotifierProvider(
            create: (_) => HomeViewModel(),
            child: const HomeScreen(),
          ),
          '/categories': (_) => ChangeNotifierProvider(
            create: (_) => CategoriesViewModel(),
            child: const CategoriesScreen(),
          ),
          '/search': (_) => ChangeNotifierProvider(
            create: (_) => SearchViewModel(),
            child: const SearchScreen(),
          ),
          '/profile': (_) => ChangeNotifierProvider(
            create: (_) => ProfileViewModel(),
            child: const ProfileScreen(),
          ),
          '/admin': (_) => ChangeNotifierProvider(
            create: (_) => AdminViewModel(),
            child: const AdminScreen(),
          ),
        },
      ),
    );
  }
}