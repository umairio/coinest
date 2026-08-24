import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../providers/expense_provider.dart';
import 'package:flutter/material.dart';

class ExportService {
  static final ExportService _instance = ExportService._internal();
  factory ExportService() => _instance;
  ExportService._internal();

  Future<void> exportToCSV(
      ExpenseProvider provider, BuildContext context) async {
    try {
      Directory? directory;
      if (Platform.isAndroid) {
        directory = Directory('/storage/emulated/0/Download');
      } else if (Platform.isIOS) {
        directory = await getApplicationDocumentsDirectory();
      } else {
        directory = await getDownloadsDirectory();
      }
      if (directory == null) throw Exception('Cannot access storage directory');

      final csvContent = StringBuffer();
      csvContent.writeln('Date,Category,Amount,Description');
      for (var expense in provider.expenses) {
        csvContent.writeln(
          '${expense.date.toIso8601String()},'
          '${expense.category},'
          '${expense.amount},'
          '${expense.description.replaceAll(",", ";")}',
        );
      }
      csvContent.writeln('\nSummary');
      csvContent.writeln('Total Budget,${provider.monthlyIncome}');
      csvContent.writeln('Total Expenses,${provider.totalExpenses}');
      csvContent.writeln('Remaining Budget,${provider.remainingBudget}');

      final file = File(
          '${directory.path}/expense_report_${DateTime.now().toIso8601String().split('T')[0]}.csv');
      await file.writeAsString(csvContent.toString());

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('CSV exported to: ${file.path}'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error exporting data: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
