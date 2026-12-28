import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/transaction_record.dart';
import '../models/transaction_type.dart';
import '../providers/finance_provider.dart';
import '../providers/wallet_provider.dart';
import '../services/backup_service.dart';
import '../services/export_service.dart';
import '../services/notification_service.dart';
import '../utils/app_version.dart';
import '../utils/categories.dart';
import '../utils/responsive.dart';
import '../utils/theme.dart';
import 'widgets/theme_picker.dart';
import 'edit_log_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _isNotificationsEnabled = false;
  final _notificationService = NotificationService();
  final _exportService = ExportService();
  final _backupService = BackupService();

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isNotificationsEnabled = prefs.getBool('notifications_enabled') ?? false;
    });
  }

  Future<void> _toggleNotifications(bool value) async {
    if (value && !await _notificationService.requestPermission()) {
      _showSnack('Allow notifications for Coinest in phone settings',
          isError: true);
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notifications_enabled', value);

    setState(() {
      _isNotificationsEnabled = value;
    });

    if (!mounted) return;

    final provider = Provider.of<FinanceProvider>(context, listen: false);

    if (value) {
      await _notificationService.scheduleDailyReminder(provider);
    } else {
      await _notificationService.cancelReminder();
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text(value ? 'Notifications enabled' : 'Notifications disabled'),
        backgroundColor: AppTheme.accentColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  Future<void> _exportData() async {
    final provider = Provider.of<FinanceProvider>(context, listen: false);
    await _exportService.exportToCSV(provider, context);
  }

  Future<void> _createBackup() async {
    try {
      final content = await _backupService
          .createBackup(await SharedPreferences.getInstance());
      final directory = Platform.isAndroid
          ? Directory('/storage/emulated/0/Download')
          : Platform.isIOS
              ? await getApplicationDocumentsDirectory()
              : await getDownloadsDirectory();
      if (directory == null) throw Exception('Cannot access storage directory');
      final stamp = DateTime.now()
          .toIso8601String()
          .split('.')
          .first
          .replaceAll(':', '-');
      final file = File('${directory.path}/coinest_backup_$stamp.json');
      await file.writeAsString(content);
      _showSnack('Backup saved to: ${file.path}');
    } catch (e) {
      _showSnack('Error creating backup: $e', isError: true);
    }
  }

  Future<void> _restoreBackup() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true,
      );
      final bytes = result?.files.first.bytes;
      if (bytes == null || !mounted) return;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Restore Backup'),
          content: const Text(
              'This replaces all current transactions, wallets and budgets with the backup.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
              child: const Text('Restore'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;

      final finance = Provider.of<FinanceProvider>(context, listen: false);
      final wallets = Provider.of<WalletProvider>(context, listen: false);
      final prefs = await SharedPreferences.getInstance();
      await _backupService.restoreBackup(utf8.decode(bytes), prefs);
      ThemeSettings.instance.load(prefs);
      await prefs.remove('edit_log');
      await finance.reload();
      await wallets.reload();

      final reminders = prefs.getBool(BackupService.notificationsKey) ?? false;
      if (reminders) {
        await _notificationService.scheduleDailyReminder(finance);
      } else {
        await _notificationService.cancelReminder();
      }
      if (mounted) setState(() => _isNotificationsEnabled = reminders);
      _showSnack('Backup restored');
    } catch (e) {
      _showSnack('Error restoring backup: $e', isError: true);
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppTheme.errorColor : AppTheme.accentColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  Future<void> _importCSV() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
        withData: true,
      );
      if (result == null) return;

      final bytes = result.files.first.bytes;
      if (bytes == null) {
        _showSnack('Could not read the file. Please try again.', isError: true);
        return;
      }

      final csvString = utf8.decode(bytes).replaceFirst('\uFEFF', '');
      // Parse the whole document so quoted commas and multiline notes survive
      // a round trip. Both old LF exports and CRLF CSV files are supported.
      final rows = const CsvToListConverter(shouldParseNumbers: false)
          .convert(
            csvString,
            eol: csvString.split('\n').first.endsWith('\r') ? '\r\n' : '\n',
          )
          .where((row) => row.any((cell) => cell.toString().trim().isNotEmpty))
          .toList();
      if (rows.length < 2) {
        throw Exception('Invalid CSV format: file is empty or has no data');
      }

      final header =
          rows.first.map((c) => c.toString().trim().toLowerCase()).toList();
      final typeIdx = header.indexOf('type');
      final dateIdx = header.indexOf('date');
      final amountIdx = header.indexOf('amount');
      final categoryIdx = header.indexOf('category');
      final descIdx = header.indexOf('description');
      final idIdx = header.indexOf('id');
      final contactIdx = header.indexOf('contact');
      final cashIdx = header.indexOf('countsascash');
      final walletIdx = header.indexOf('walletid');
      final requiredIdx = [typeIdx, dateIdx, amountIdx, categoryIdx];
      if (requiredIdx.contains(-1)) {
        throw Exception(
            'CSV must have Type, Date, Amount, and Category columns');
      }
      final maxRequiredIdx = requiredIdx.reduce((a, b) => a > b ? a : b);

      final prefs = await SharedPreferences.getInstance();
      final existingCustomExpense =
          prefs.getStringList(Categories.customExpenseCategoriesKey) ?? [];
      final existingCustomIncome =
          prefs.getStringList(Categories.customIncomeCategoriesKey) ?? [];
      final newExpenseCats = <String>{};
      final newIncomeCats = <String>{};

      // Case-insensitive lookup so e.g. "food" in the source data resolves to
      // the canonical "Food" rather than becoming a separate category. Built-in
      // categories are spread LAST so they always win the casing even if an
      // earlier (pre-fix) import already saved a wrongly-cased custom entry.
      final expenseCanonical = <String, String>{
        for (final c in [...existingCustomExpense, ...Categories.expense])
          c.toLowerCase(): c,
      };
      final incomeCanonical = <String, String>{
        for (final c in [...existingCustomIncome, ...Categories.income])
          c.toLowerCase(): c,
      };

      const uuid = Uuid();
      final parsed = <TransactionRecord>[];
      var skipped = 0;

      for (var i = 1; i < rows.length; i++) {
        final row = rows[i];
        if (row.length <= maxRequiredIdx) {
          skipped++;
          continue;
        }

        final typeStr = row[typeIdx].toString().trim().toLowerCase();
        final type = typeStr == 'income'
            ? TransactionType.income
            : typeStr == 'expense'
                ? TransactionType.expense
                : null;
        if (type == null) {
          skipped++;
          continue;
        }

        final amount = double.tryParse(row[amountIdx].toString().trim());
        if (amount == null) {
          skipped++;
          continue;
        }

        DateTime? date;
        try {
          date = DateTime.parse(row[dateIdx].toString().trim());
        } catch (_) {
          date = null;
        }
        if (date == null) {
          skipped++;
          continue;
        }

        var category = row[categoryIdx].toString().trim();
        if (category.isEmpty) category = 'Other';
        final canonical = (type == TransactionType.expense
            ? expenseCanonical
            : incomeCanonical)[category.toLowerCase()];
        if (canonical != null) category = canonical;

        final description = (descIdx != -1 && row.length > descIdx)
            ? row[descIdx].toString().trim()
            : '';

        String? optionalValue(int index) {
          if (index < 0 || row.length <= index) return null;
          final value = row[index].toString().trim();
          return value.isEmpty ? null : value;
        }

        final cashValue = optionalValue(cashIdx)?.toLowerCase();
        if (cashValue != null &&
            !['0', '1', 'false', 'true'].contains(cashValue)) {
          skipped++;
          continue;
        }

        parsed.add(TransactionRecord(
          id: optionalValue(idIdx) ?? uuid.v4(),
          type: type,
          category: category,
          amount: amount,
          date: date,
          description: description,
          contact: optionalValue(contactIdx),
          countsAsCash: cashValue != '0' && cashValue != 'false',
          walletId: optionalValue(walletIdx),
        ));

        if (type == TransactionType.expense) {
          if (!Categories.expense.contains(category) &&
              !existingCustomExpense.contains(category)) {
            newExpenseCats.add(category);
          }
        } else {
          if (!Categories.income.contains(category) &&
              !existingCustomIncome.contains(category)) {
            newIncomeCats.add(category);
          }
        }
      }

      if (!mounted) return;
      final shouldReplace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Import Options'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Found ${parsed.length} transactions to import'
                  '${skipped > 0 ? ' ($skipped skipped)' : ''}.'),
              const SizedBox(height: 16),
              const Text('How would you like to import the data?'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Append'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
              child: const Text('Replace All'),
            ),
          ],
        ),
      );
      if (shouldReplace == null) return;

      if (newExpenseCats.isNotEmpty) {
        await prefs.setStringList(
          Categories.customExpenseCategoriesKey,
          [...existingCustomExpense, ...newExpenseCats],
        );
      }
      if (newIncomeCats.isNotEmpty) {
        await prefs.setStringList(
          Categories.customIncomeCategoriesKey,
          [...existingCustomIncome, ...newIncomeCats],
        );
      }

      if (!mounted) return;
      final provider = Provider.of<FinanceProvider>(context, listen: false);
      if (shouldReplace) {
        await provider.clearAllData();
      }
      final imported = await provider.bulkImportTransactions(parsed);
      final incomeCount = parsed.where((t) => t.isIncome).length;
      final expenseCount = parsed.length - incomeCount;

      _showSnack(
        '${shouldReplace ? 'Replaced all data. ' : ''}'
        'Imported $imported ($expenseCount expense, $incomeCount income). '
        'Skipped $skipped.',
      );
    } catch (e) {
      _showSnack('Error importing CSV: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(Responsive.padding(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: EdgeInsets.all(Responsive.padding(context)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'App Settings',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  SizedBox(height: Responsive.spacing(context)),
                  ListTile(
                    leading: Icon(Icons.history_rounded,
                        color: AppTheme.accentColor),
                    title: const Text('Edit log'),
                    subtitle: const Text('See and undo your changes'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                          builder: (_) => const EditLogPage()),
                    ),
                  ),
                  _buildSettingTile(
                    icon: Icons.notifications,
                    title: 'Expense Reminders',
                    subtitle: 'Get notified to add daily expenses',
                    value: _isNotificationsEnabled,
                    onChanged: _toggleNotifications,
                  ),
                  SizedBox(height: Responsive.spacing(context)),
                  SizedBox(
                    height: Responsive.buttonHeight(context),
                    child: ElevatedButton.icon(
                      onPressed: _exportData,
                      icon: const Icon(Icons.download),
                      label: const Text('Export Data to CSV'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentColor,
                        foregroundColor: AppTheme.primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: Responsive.spacing(context)),
                  SizedBox(
                    height: Responsive.buttonHeight(context),
                    child: ElevatedButton.icon(
                      onPressed: _importCSV,
                      icon: const Icon(Icons.upload_file),
                      label: const Text('Import Data from CSV'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentColor,
                        foregroundColor: AppTheme.primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: Responsive.spacing(context)),
                  SizedBox(
                    height: Responsive.buttonHeight(context),
                    child: ElevatedButton.icon(
                      onPressed: _createBackup,
                      icon: const Icon(Icons.save),
                      label: const Text('Full Backup'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentColor,
                        foregroundColor: AppTheme.primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: Responsive.spacing(context)),
                  SizedBox(
                    height: Responsive.buttonHeight(context),
                    child: ElevatedButton.icon(
                      onPressed: _restoreBackup,
                      icon: const Icon(Icons.restore),
                      label: const Text('Restore Backup'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentColor,
                        foregroundColor: AppTheme.primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: Responsive.spacing(context)),
                  SizedBox(
                    height: Responsive.buttonHeight(context),
                    child: ElevatedButton(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Clear All Data'),
                            content: const Text(
                              'Are you sure you want to clear all your expenses and income data? This action cannot be undone.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () {
                                  final provider = Provider.of<FinanceProvider>(
                                    context,
                                    listen: false,
                                  );
                                  provider.clearAllData();
                                  Navigator.pop(context);
                                  _showSnack('All data cleared');
                                },
                                child: Text(
                                  'Clear',
                                  style: TextStyle(color: AppTheme.errorColor),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.errorColor,
                        foregroundColor: AppTheme.primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Clear All Data',
                        style: TextStyle(
                          fontSize: Responsive.body(context),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: Responsive.spacing(context)),
          Card(
            child: Padding(
              padding: EdgeInsets.all(Responsive.padding(context)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Theme', style: Theme.of(context).textTheme.titleLarge),
                  SizedBox(height: Responsive.spacing(context)),
                  const ThemePicker(),
                ],
              ),
            ),
          ),
          SizedBox(height: Responsive.spacing(context)),
          Card(
            child: Padding(
              padding: EdgeInsets.all(Responsive.padding(context)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'About',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  SizedBox(height: Responsive.spacing(context)),
                  _buildInfoTile(
                    icon: Icons.info,
                    title: 'Version',
                    trailing: appVersion,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.accentColor),
      title: Text(
        title,
        style: Theme.of(context).textTheme.bodyLarge,
      ),
      subtitle: Text(
        subtitle,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeThumbColor: AppTheme.accentColor,
      ),
    );
  }

  Widget _buildInfoTile({
    required IconData icon,
    required String title,
    required dynamic trailing,
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.accentColor),
      title: Text(
        title,
        style: Theme.of(context).textTheme.bodyLarge,
      ),
      trailing: trailing is String
          ? Text(
              trailing,
              style: Theme.of(context).textTheme.bodyLarge,
            )
          : Icon(trailing as IconData, color: AppTheme.accentColor),
      onTap: onTap,
    );
  }
}
