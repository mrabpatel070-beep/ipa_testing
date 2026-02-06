import 'package:provider/provider.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

// Config & Theme
import 'config/theme.dart';

// Providers
import 'providers/auth_provider.dart';
import 'providers/lead_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/session_provider.dart';
import 'providers/location_tracking_provider.dart';
import 'providers/admin_tracking_provider.dart';
import 'providers/reports_provider.dart';
import 'providers/login_session_provider.dart';

// Screens
import 'screens/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/navigation/main_navigation.dart';
import 'screens/leads/lead_detail_screen.dart';
import 'screens/leads/leads_list_screen.dart';
import 'screens/export/export_screen.dart';
import 'screens/admin/admin_panel_screen.dart';
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/admin/product_management_screen.dart';
import 'screens/admin/reports/reports_screen.dart';
import 'screens/category_detail_screen.dart';
import 'screens/analytics/analytics_screen.dart';
import 'screens/follow_up/follow_up_leads_screen.dart';

import 'services/notification_service.dart';
import 'services/notification_action_handler.dart';
import 'services/background_location_service.dart';
import 'services/followup_scheduler.dart';
import 'widgets/app_lifecycle_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  // 🚀 Initialize Enterprise Systems
  await NotificationService().initialize();

  // Initialize Enterprise Scheduler (timezone only)
  await FollowUpScheduler().initialize();

  await BackgroundLocationService().initialize();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => LeadProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => SessionProvider()),
        ChangeNotifierProvider(create: (_) => LocationTrackingProvider()),
        ChangeNotifierProvider(create: (_) => AdminTrackingProvider()),
        ChangeNotifierProvider(create: (_) => ReportsProvider()),
        ChangeNotifierProvider(create: (_) => LoginSessionProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return AppLifecycleManager(
            child: MaterialApp(
              // Global navigator key for notification deep linking
              navigatorKey: NotificationActionHandler.navigatorKey,
              title: 'LeadBook',
              debugShowCheckedModeBanner: false,
              // Dynamic Theme Switching
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: themeProvider.themeMode,
              home: const SplashScreen(),
              routes: {
                // ============ AUTH ROUTES ============
                '/splash': (context) => const SplashScreen(),
                '/login': (context) => const LoginScreen(),
                '/register': (context) => const RegisterScreen(),

                // ============ MAIN NAVIGATION ROUTES ============
                '/home': (context) => const MainNavigation(initialIndex: 0),
                '/leads': (context) => const MainNavigation(initialIndex: 1),
                '/add-lead': (context) => const MainNavigation(initialIndex: 2),
                '/profile': (context) => const MainNavigation(initialIndex: 3),

                // ============ STANDALONE SCREENS ============
                '/leads-list': (context) => const LeadsListScreen(),
                '/analytics': (context) => const AnalyticsScreen(),
                '/export': (context) => const ExportScreen(),
                '/admin': (context) => const AdminDashboardScreen(),
                '/reports': (context) => const ReportsScreen(),
                '/product-management':
                    (context) => const ProductManagementScreen(),
                '/follow-up-leads': (context) => const FollowUpLeadsScreen(),
              },
              onGenerateRoute: (settings) {
                if (settings.name == '/lead-detail') {
                  final args = settings.arguments as Map<String, dynamic>?;
                  if (args != null && args.containsKey('lead')) {
                    return MaterialPageRoute(
                      builder:
                          (context) => LeadDetailScreen(lead: args['lead']),
                    );
                  }
                } else if (settings.name == '/category-detail') {
                  final args = settings.arguments as Map<String, dynamic>?;
                  if (args != null &&
                      args.containsKey('category') &&
                      args.containsKey('companyId')) {
                    return MaterialPageRoute(
                      builder:
                          (context) => CategoryDetailScreen(
                            category: args['category'],
                            companyId: args['companyId'],
                          ),
                    );
                  }
                }
                return null;
              },
            ),
          );
        },
      ),
    );
  }
}
