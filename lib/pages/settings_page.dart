import 'dart:math' show min;

import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/expense_provider.dart';
import '../services/export_service.dart';
import '../services/notification_service.dart';
import '../utils/responsive.dart';
import '../utils/theme.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _formKey = GlobalKey<FormState>();
  final _incomeController = TextEditingController();
  bool _isNotificationsEnabled = false;
  final _notificationService = NotificationService();
  final _exportService = ExportService();

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _incomeController.text =
          prefs.getDouble('monthly_income')?.toString() ?? '';
      _isNotificationsEnabled = prefs.getBool('notifications_enabled') ?? false;
    });
  }

  Future<void> _updateIncome() async {
    if (_formKey.currentState!.validate()) {
      final prefs = await SharedPreferences.getInstance();
      final monthlyIncome = double.parse(_incomeController.text);

      await prefs.setDouble('monthly_income', monthlyIncome);

      if (!mounted) return;

      final provider = Provider.of<ExpenseProvider>(context, listen: false);
      provider.setMonthlyIncome(monthlyIncome);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Monthly income updated'),
          backgroundColor: AppTheme.accentColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  Future<void> _toggleNotifications(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notifications_enabled', value);

    setState(() {
      _isNotificationsEnabled = value;
    });

    if (!mounted) return;

    final provider = Provider.of<ExpenseProvider>(context, listen: false);

    if (value) {
      await _notificationService.scheduleDailyReminder(provider);
    } else {
      await _notificationService.cancelReminder();
    }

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
    final provider = Provider.of<ExpenseProvider>(context, listen: false);
    await _exportService.exportToCSV(provider, context);
  }

  Future<void> _importCSV() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
        withData: true, // Ensure we get the file data
      );

      if (result == null) {
        debugPrint("No file selected");
        return;
      }

      debugPrint("File picked: ${result.files.first.name}");
      debugPrint("File size: ${result.files.first.size} bytes");

      final bytes = result.files.first.bytes;
      if (bytes == null) {
        debugPrint("File bytes are null");
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Could not read the file. Please try again.'),
            backgroundColor: AppTheme.errorColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
        return;
      }

      debugPrint("File bytes length: ${bytes.length}");
      final csvString = String.fromCharCodes(bytes);
      debugPrint("CSV string length: ${csvString.length}");
      debugPrint(
          "First 100 characters of CSV: ${csvString.substring(0, min(100, csvString.length))}");

      // Split the CSV string into lines and parse each line
      final lines = csvString.split('\n');
      debugPrint("Number of lines: ${lines.length}");

      if (lines.isEmpty || lines.length < 2) {
        throw Exception('Invalid CSV format: File is empty or has no data');
      }

      final provider = Provider.of<ExpenseProvider>(context, listen: false);
      // First, scan for summary rows to extract Total Budget
      double? csvMonthlyIncome;
      for (var i = 1; i < lines.length; i++) {
        if (lines[i].trim().isEmpty) continue;
        final row = const CsvToListConverter().convert(lines[i])[0];
        final label = row[0].toString().toLowerCase();
        if (label.contains('total budget') && row.length >= 2) {
          final value = double.tryParse(row[1].toString());
          if (value != null) {
            csvMonthlyIncome = value;
            break;
          }
        }
      }

      // Show dialog to choose between replace or append
      final shouldReplace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Import Options'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Found ${lines.length - 1} expenses to import.'),
              const SizedBox(height: 16),
              const Text('How would you like to import the data?'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false), // Append
              child: const Text('Append'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true), // Replace
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.errorColor,
              ),
              child: const Text('Replace All'),
            ),
          ],
        ),
      );

      if (shouldReplace == null) return; // User cancelled

      if (shouldReplace) {
        provider.clearAllData();
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('monthly_income');
        if (csvMonthlyIncome != null) {
          await prefs.setDouble('monthly_income', csvMonthlyIncome);
          provider.setMonthlyIncome(csvMonthlyIncome);
          setState(() {
            _incomeController.text = csvMonthlyIncome.toString();
          });
        }
      }

      // Now process and add expenses as before
      for (var i = 1; i < lines.length; i++) {
        if (lines[i].trim().isEmpty) continue;
        final row = const CsvToListConverter().convert(lines[i])[0];
        // Skip summary rows
        final label = row[0].toString().toLowerCase();
        if (label.contains('summary') ||
            label.contains('total') ||
            label.contains('remaining')) {
          continue;
        }
        if (row.length != 4 || row[0].toString().trim().isEmpty) {
          continue;
        }
        final dateStr = row[0].toString();
        final category = row[1].toString();
        final amount = double.tryParse(row[2].toString());
        final description = row[3].toString();
        if (amount == null) continue;
        DateTime date;
        try {
          date = DateTime.parse(dateStr);
        } catch (e) {
          continue;
        }
        final currentMonth = DateTime.now();
        if (date.year == currentMonth.year &&
            date.month == currentMonth.month) {
          provider.addExpense(
            category: category,
            amount: amount,
            date: date,
            description: description,
          );
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            shouldReplace
                ? 'Successfully replaced all data with ${lines.length - 1} expenses'
                : 'Successfully imported ${lines.length - 1} expenses',
          ),
          backgroundColor: AppTheme.accentColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      debugPrint("Error in _importCSV: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error importing CSV: ${e.toString()}'),
          backgroundColor: AppTheme.errorColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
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
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Monthly Income',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    SizedBox(height: Responsive.spacing(context)),
                    TextFormField(
                      controller: _incomeController,
                      decoration: InputDecoration(
                        labelText: 'Enter your monthly income',
                        labelStyle: const TextStyle(color: AppTheme.textColor),
                        prefixText: 'Rs. ',
                        prefixStyle: const TextStyle(color: AppTheme.textColor),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.refresh,
                              color: AppTheme.accentColor),
                          onPressed: () async {
                            final prefs = await SharedPreferences.getInstance();
                            final income =
                                prefs.getDouble('monthly_income') ?? 0.0;
                            setState(() {
                              _incomeController.text = income.toString();
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text('Monthly income refreshed'),
                                backgroundColor: AppTheme.accentColor,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      style: const TextStyle(color: AppTheme.textColor),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your monthly income';
                        }
                        if (double.tryParse(value) == null) {
                          return 'Please enter a valid number';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: Responsive.spacing(context)),
                    SizedBox(
                      height: Responsive.buttonHeight(context),
                      child: ElevatedButton(
                        onPressed: _updateIncome,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.accentColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Update Income',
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
          ),
          SizedBox(height: Responsive.spacing(context)),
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
                        foregroundColor: Colors.white,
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
                        foregroundColor: Colors.white,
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
                                  final provider = Provider.of<ExpenseProvider>(
                                    context,
                                    listen: false,
                                  );
                                  provider.clearAllData();
                                  Navigator.pop(context);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: const Text('All data cleared'),
                                      backgroundColor: AppTheme.accentColor,
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  );
                                },
                                child: const Text(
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
                        foregroundColor: Colors.white,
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
                  Text(
                    'About',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  SizedBox(height: Responsive.spacing(context)),
                  _buildInfoTile(
                    icon: Icons.info,
                    title: 'Version',
                    trailing: '1.3.0',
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

  @override
  void dispose() {
    _incomeController.dispose();
    super.dispose();
  }
}
