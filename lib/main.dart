import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/auth_screens.dart';
import 'screens/dashboard_screen.dart';
import 'screens/events_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/scanner_screens.dart';
import 'services/api_client.dart';
import 'widgets/ui_kit.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NiaLikeMobileApp());
}

class NiaLikeMobileApp extends StatelessWidget {
  const NiaLikeMobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: brandColor,
      primary: brandColor,
      surface: Colors.white,
    );

    return MaterialApp(
      title: 'NiaLike',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: const Color(0xFFF7F7F8),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: inkColor,
          elevation: 0,
          scrolledUnderElevation: 0.5,
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE4E4E7)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE4E4E7)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: brandColor, width: 1.5),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            textStyle:
                const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFECECEC)),
          ),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final prefs = await SharedPreferences.getInstance();
    final firstRun = !(prefs.getBool('nialike_onboarding_complete') ?? false);
    final ok = await ApiClient.instance.restoreSession();
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;

    Widget destination;
    if (firstRun) {
      destination = const OnboardingScreen();
    } else {
      destination = ok ? const MainShell() : const LoginScreen();
    }

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, animation, __) => destination,
        transitionDuration: const Duration(milliseconds: 500),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF8FA), Colors.white],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Hero(
                  tag: 'nialike-logo',
                  child: Image.asset('assets/logo.png', width: 230),
                ),
                const SizedBox(height: 34),
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.5, color: brandColor),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _pages = [
    (
      icon: Icons.favorite_rounded,
      title: 'Plan every detail',
      text:
          'Keep guests, invitations, payments, budgets and event plans together.',
    ),
    (
      icon: Icons.forum_rounded,
      title: 'Stay beautifully connected',
      text:
          'Send invitations and messages while tracking delivery from one place.',
    ),
    (
      icon: Icons.insights_rounded,
      title: 'See your progress',
      text:
          'Follow collections, attendance and event activity as your celebration grows.',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('nialike_onboarding_complete', true);
    if (!mounted) return;

    final ok = await ApiClient.instance.restoreSession();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
          builder: (_) => ok ? const MainShell() : const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 700;
            return Column(
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Image.asset('assets/icon.png', width: 40, height: 40),
                      TextButton(onPressed: _finish, child: const Text('Skip')),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: _pages.length,
                    onPageChanged: (page) => setState(() => _page = page),
                    itemBuilder: (context, index) {
                      final item = _pages[index];
                      return Center(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.symmetric(
                              horizontal: wide ? 48 : 28, vertical: 24),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 620),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: wide ? 220 : 180,
                                  height: wide ? 220 : 180,
                                  decoration: BoxDecoration(
                                    color: brandColor.withValues(alpha: 0.08),
                                    borderRadius:
                                        BorderRadius.circular(wide ? 44 : 36),
                                  ),
                                  child: Icon(item.icon,
                                      size: wide ? 92 : 78, color: brandColor),
                                ),
                                const SizedBox(height: 42),
                                Text(item.title,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        fontSize: wide ? 38 : 28,
                                        height: 1.1,
                                        fontWeight: FontWeight.w800,
                                        color: inkColor)),
                                const SizedBox(height: 14),
                                Text(item.text,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        fontSize: wide ? 17 : 15,
                                        height: 1.5,
                                        color: mutedColor)),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 620),
                    child: Row(
                      children: [
                        Row(
                          children: List.generate(
                            _pages.length,
                            (index) => AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.only(right: 6),
                              width: _page == index ? 24 : 8,
                              height: 8,
                              decoration: BoxDecoration(
                                  color: _page == index
                                      ? brandColor
                                      : const Color(0xFFE4E4E7),
                                  borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ),
                        const Spacer(),
                        FilledButton(
                          onPressed: _page == _pages.length - 1
                              ? _finish
                              : () => _controller.nextPage(
                                  duration: const Duration(milliseconds: 350),
                                  curve: Curves.easeOutCubic),
                          style: FilledButton.styleFrom(
                              minimumSize: const Size(118, 48)),
                          child: Text(_page == _pages.length - 1
                              ? 'Get started'
                              : 'Next'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(onOpenEvents: () => setState(() => _index = 1)),
      const EventsScreen(),
      ScannerHomeScreen(active: _index == 2),
      const ProfileScreen(),
    ];

    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 900;
      final body = IndexedStack(index: _index, children: pages);

      if (wide) {
        return Scaffold(
          body: Row(
            children: [
              NavigationRail(
                selectedIndex: _index,
                onDestinationSelected: (i) => setState(() => _index = i),
                labelType: NavigationRailLabelType.all,
                backgroundColor: Colors.white,
                indicatorColor: brandColor.withValues(alpha: 0.12),
                leading: Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 18),
                  child: Image.asset('assets/icon.png', width: 38, height: 38),
                ),
                destinations: const [
                  NavigationRailDestination(
                      icon: Icon(Icons.dashboard_outlined),
                      selectedIcon:
                          Icon(Icons.dashboard_rounded, color: brandColor),
                      label: Text('Dashboard')),
                  NavigationRailDestination(
                      icon: Icon(Icons.event_outlined),
                      selectedIcon:
                          Icon(Icons.event_rounded, color: brandColor),
                      label: Text('Events')),
                  NavigationRailDestination(
                      icon: Icon(Icons.qr_code_scanner_outlined),
                      selectedIcon: Icon(Icons.qr_code_scanner_rounded,
                          color: brandColor),
                      label: Text('Scan')),
                  NavigationRailDestination(
                      icon: Icon(Icons.person_outline_rounded),
                      selectedIcon:
                          Icon(Icons.person_rounded, color: brandColor),
                      label: Text('Profile')),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(
                  child: Center(
                      child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1100),
                          child: body))),
            ],
          ),
        );
      }

      return Scaffold(
        body: body,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          height: 72,
          elevation: 0,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          indicatorColor: brandColor.withValues(alpha: 0.12),
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard_rounded, color: brandColor),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.event_outlined),
              selectedIcon: Icon(Icons.event_rounded, color: brandColor),
              label: 'Events',
            ),
            NavigationDestination(
              icon: Icon(Icons.qr_code_scanner_outlined),
              selectedIcon:
                  Icon(Icons.qr_code_scanner_rounded, color: brandColor),
              label: 'Scan',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded, color: brandColor),
              label: 'Profile',
            ),
          ],
        ),
      );
    });
  }
}

void navigateToLogin(BuildContext context, {String? message}) {
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => LoginScreen(notice: message)),
    (_) => false,
  );
}
