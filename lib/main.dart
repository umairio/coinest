import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'providers/finance_provider.dart';
import 'providers/wallet_provider.dart';
import 'pages/dashboard_page.dart';
import 'pages/add_transaction_page.dart';
import 'pages/history_page.dart';
import 'pages/reports_page.dart';
import 'pages/ledger_page.dart';
import 'pages/settings_page.dart';
import 'utils/theme.dart';
import 'utils/responsive.dart';
import 'pages/widgets/app_bottom_navigation.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  ThemeSettings.instance.load(prefs);
  await NotificationService().initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (context) {
            final finance = FinanceProvider(prefs);
            finance.addListener(
                () => NotificationService().scheduleDailyReminder(finance));
            return finance;
          },
        ),
        ChangeNotifierProvider(
          create: (context) => WalletProvider(),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _settings = ThemeSettings.instance;

  @override
  void initState() {
    super.initState();
    AppTheme.palette = _settings.palette;
    _settings.addListener(_applyTheme);
  }

  @override
  void dispose() {
    _settings.removeListener(_applyTheme);
    super.dispose();
  }

  void _applyTheme() {
    AppTheme.palette = _settings.palette;
    // Colours are read straight from AppTheme, so every widget has to rebuild,
    // including const ones. This keeps the open screen and what is typed in it.
    void rebuild(Element element) {
      element.markNeedsBuild();
      element.visitChildren(rebuild);
    }

    rebuild(context as Element);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Coinest',
      theme: AppTheme.data,
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;

  bool _headerVisible = true;

  bool _onScroll(UserScrollNotification scroll) {
    final metrics = scroll.metrics;
    if (metrics.axis != Axis.vertical) return false;
    var visible = _headerVisible;
    if (scroll.direction == ScrollDirection.forward) visible = true;
    if (scroll.direction == ScrollDirection.reverse) visible = false;
    if (visible != _headerVisible) setState(() => _headerVisible = visible);
    return false;
  }

  Widget _buildHeader(BuildContext context) {
    return AppBar(
      primary: false,
      centerTitle: false,
      automaticallyImplyLeading: false,
      toolbarHeight: DashboardPage.headerHeight,
      titleSpacing: 20,
      title: Semantics(
        header: true,
        child: Row(
          children: [
            Image.asset('assets/logo/coinest-mark.png', width: 58, height: 58),
            const SizedBox(width: 12),
            Text('Coinest', style: Theme.of(context).textTheme.titleLarge),
          ],
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: IconButton.filledTonal(
            tooltip: 'Settings',
            icon: const Icon(Icons.tune_rounded, size: 22),
            style: IconButton.styleFrom(
              backgroundColor: AppTheme.secondaryColor,
              foregroundColor: AppTheme.mutedTextColor,
            ),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  appBar: AppBar(
                    title: const Text('Settings'),
                    centerTitle: false,
                  ),
                  body: const SettingsPage(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Pages scroll behind the glass navigation bar.
      extendBody: true,
      // The header floats over the home screen. It fades out in place on
      // scrolling down and back in on the way up.
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            NotificationListener<UserScrollNotification>(
              onNotification: _onScroll,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                      maxWidth: Responsive.maxContentWidth),
                  child: IndexedStack(
                    index: _selectedIndex,
                    children: const [
                      DashboardPage(),
                      HistoryPage(),
                      AddTransactionPage(),
                      LedgerPage(),
                      ReportsPage(),
                    ],
                  ),
                ),
              ),
            ),
            // Only the home screen has a header.
            if (_selectedIndex == 0)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: DashboardPage.headerHeight,
                child: IgnorePointer(
                  ignoring: !_headerVisible,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 150),
                    opacity: _headerVisible ? 1 : 0,
                    child: _buildHeader(context),
                  ),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: AppBottomNavigation(
        selectedIndex: _selectedIndex,
        onSelected: (index) => setState(() {
          _selectedIndex = index;
          _headerVisible = true;
        }),
      ),
    );
  }
}
