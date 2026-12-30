import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'services/auth_service.dart';
import 'services/database_service.dart';
import 'services/location_service.dart';
import 'services/language_service.dart';
import 'widgets/role_switcher_bar.dart';
import 'screens/home_screen.dart';
import 'screens/search/medicine_search_screen.dart';
import 'screens/pharmacy/pharmacy_list_screen.dart';
import 'screens/rep/pharmacy_dashboard_screen.dart';
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/reviewer/content_review_screen.dart';
import 'screens/customer/saved_items_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/animated_splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LanguageService().loadI18n();
  runApp(const PharmaFindApp());
}

class PharmaFindScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}

class PharmaFindApp extends StatelessWidget {
  const PharmaFindApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PharmaFind',
      debugShowCheckedModeBanner: false,
      scrollBehavior: PharmaFindScrollBehavior(),
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F766E),
          primary: const Color(0xFF0F766E),
          secondary: const Color(0xFF14B8A6),
          surface: Colors.white,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF0F172A),
          elevation: 0.5,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0.5,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
      ),
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        final width = MediaQuery.sizeOf(context).width;
        if (width <= 640) return child;
        return Container(
          color: const Color(0xFFE2E8F0),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Material(
                elevation: 10,
                child: child,
              ),
            ),
          ),
        );
      },
      home: const AnimatedSplashScreen(),
    );
  }
}

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  final AuthService _authService = AuthService();
  final DatabaseService _dbService = DatabaseService();
  final LocationService _locationService = LocationService();
  final LanguageService _langService = LanguageService();

  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _authService.addListener(_onStateChange);
    _dbService.addListener(_onStateChange);
    _langService.addListener(_onStateChange);
  }

  @override
  void dispose() {
    _authService.removeListener(_onStateChange);
    _dbService.removeListener(_onStateChange);
    _langService.removeListener(_onStateChange);
    super.dispose();
  }

  void _onStateChange() {
    setState(() {});
  }

  Widget _buildRoleSpecificTab() {
    final user = _authService.currentUser;
    if (user.isAdmin) {
      return AdminDashboardScreen(
        authService: _authService,
        dbService: _dbService,
      );
    } else if (user.isPharmacyRep) {
      return PharmacyDashboardScreen(
        authService: _authService,
        dbService: _dbService,
      );
    } else if (user.isContentReviewer) {
      return ContentReviewScreen(
        authService: _authService,
        dbService: _dbService,
      );
    } else if (user.isCustomer) {
      return SavedItemsScreen(
        authService: _authService,
        dbService: _dbService,
      );
    } else {
      // Visitor tab
      return LoginScreen(authService: _authService);
    }
  }

  String _getRoleTabLabel() {
    final user = _authService.currentUser;
    if (user.isAdmin) return _langService.t('nav_admin');
    if (user.isPharmacyRep) return _langService.t('nav_my_pharmacy');
    if (user.isContentReviewer) return _langService.t('nav_reviews');
    if (user.isCustomer) return _langService.t('nav_saved');
    return _langService.t('nav_sign_in');
  }

  IconData _getRoleTabIcon() {
    final user = _authService.currentUser;
    if (user.isAdmin) return Icons.admin_panel_settings;
    if (user.isPharmacyRep) return Icons.store;
    if (user.isContentReviewer) return Icons.rate_review;
    if (user.isCustomer) return Icons.bookmark;
    return Icons.person_outline;
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      HomeScreen(
        authService: _authService,
        dbService: _dbService,
        locationService: _locationService,
      ),
      MedicineSearchScreen(
        authService: _authService,
        dbService: _dbService,
        locationService: _locationService,
      ),
      PharmacyListScreen(
        authService: _authService,
        dbService: _dbService,
        locationService: _locationService,
      ),
      _buildRoleSpecificTab(),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Persistent Interactive Role Switcher Banner for Evaluation (FR-03 & Test Demos)
            RoleSwitcherBar(authService: _authService),
            Expanded(child: pages[_currentIndex]),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home, color: Color(0xFF0F766E)),
            label: _langService.t('nav_home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.search_outlined),
            selectedIcon: const Icon(Icons.search, color: Color(0xFF0F766E)),
            label: _langService.t('nav_medicines'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.local_pharmacy_outlined),
            selectedIcon: const Icon(Icons.local_pharmacy, color: Color(0xFF0F766E)),
            label: _langService.t('nav_pharmacies'),
          ),
          NavigationDestination(
            icon: Icon(_getRoleTabIcon()),
            selectedIcon: Icon(_getRoleTabIcon(), color: const Color(0xFF0F766E)),
            label: _getRoleTabLabel(),
          ),
        ],
      ),
    );
  }
}
