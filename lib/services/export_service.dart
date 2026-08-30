import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../providers/finance_provider.dart';
import 'package:flutter/material.dart';

class ExportService {
  static final ExportService _instance = ExportService._internal();
  factory ExportService() => _instance;
  ExportService._internal();

  Future<void> exportToCSV(
      FinanceProvider provider, BuildContext context) async {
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
      csvContent.writeln('Type,Date,Amount,Description,Category');
      for (var transaction in provider.allTransactions) {
        csvContent.writeln(
          '${transaction.type.label},'
          '${transaction.date.toIso8601String()},'
          '${transaction.amount},'
          '${transaction.description.replaceAll(",", ";")},'
          '${transaction.category}',
        );
      }

      final file = File(
          '${directory.path}/finance_export_${DateTime.now().toIso8601String().split('T')[0]}.csv');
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
