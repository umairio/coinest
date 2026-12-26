import 'dart:io';
import 'package:csv/csv.dart';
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

      // Keep the original five columns first for older CSV consumers, and
      // include identity and ledger metadata so importing a backup can update
      // the same record rather than create an unrelated, contactless copy.
      final rows = <List<dynamic>>[
        [
          'Type',
          'Date',
          'Amount',
          'Description',
          'Category',
          'ID',
          'Contact',
          'CountsAsCash',
          'WalletId'
        ],
        for (final transaction in provider.transactionsForExport)
          [
            transaction.type.label,
            transaction.date.toIso8601String(),
            transaction.amount,
            transaction.description,
            transaction.category,
            transaction.id,
            transaction.contact ?? '',
            transaction.countsAsCash ? 1 : 0,
            transaction.walletId ?? '',
          ],
      ];
      final csvContent = const ListToCsvConverter().convert(rows);

      final file = File(
          '${directory.path}/finance_export_${DateTime.now().toIso8601String().split('T')[0]}.csv');
      await file.writeAsString(csvContent);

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
