import 'package:flutter/material.dart';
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

  static const _pageTitles = [
    'Overview',
    'History',
    'Add transaction',
    'Ledger',
    'Reports',
  ];
  static const _pageDescriptions = [
    'Your money at a glance',
    'Review your transactions',
    'Record income or an expense',
    'Track what you owe and are owed',
    'Understand your spending',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Pages scroll behind the glass navigation bar.
      extendBody: true,
      appBar: AppBar(
        centerTitle: false,
        automaticallyImplyLeading: false,
        toolbarHeight: 80,
        titleSpacing: 20,
        title: Semantics(
          header: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _pageTitles[_selectedIndex],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                _pageDescriptions[_selectedIndex],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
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
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: const [
          DashboardPage(),
          HistoryPage(),
          AddTransactionPage(),
          LedgerPage(),
          ReportsPage(),
        ],
      ),
      bottomNavigationBar: AppBottomNavigation(
        selectedIndex: _selectedIndex,
        onSelected: (index) => setState(() => _selectedIndex = index),
      ),
    );
  }
}
