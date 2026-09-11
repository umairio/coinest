import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/transaction_record.dart';
import '../providers/finance_provider.dart';
import '../utils/responsive.dart';
import '../utils/theme.dart';
import 'add_transaction_page.dart';
import 'widgets/transaction_tile.dart';

class ContactLedgerDetailPage extends StatelessWidget {
  final String contact;

  const ContactLedgerDetailPage({super.key, required this.contact});

  Future<void> _editTransaction(BuildContext context, TransactionRecord transaction) async {
    await Navigator.of(context).push<TransactionEditResult>(
      MaterialPageRoute(
        builder: (context) => AddTransactionPage(existingTransaction: transaction),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<FinanceProvider>(
      builder: (context, provider, child) {
        final transactions = provider.transactionsForContact(contact);
        final balance = provider.netReceivableForContact(contact);
        final balanceColor = balance > 0
            ? AppTheme.accentColor
            : (balance < 0 ? AppTheme.errorColor : AppTheme.textColor);
        final balanceLabel = balance > 0
            ? 'Owes you'
            : (balance < 0 ? 'You owe' : 'Settled');

        return Scaffold(
          appBar: AppBar(
            title: Text(contact),
            backgroundColor: AppTheme.accentColor,
            foregroundColor: Colors.white,
          ),
          body: Column(
            children: [
              Padding(
                padding: EdgeInsets.all(Responsive.padding(context)),
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(Responsive.padding(context)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(balanceLabel, style: Theme.of(context).textTheme.titleMedium),
                        Text(
                          NumberFormat.currency(
                            symbol: 'Rs. ',
                            locale: 'en_PK',
                            decimalDigits: 0,
                          ).format(balance.abs()),
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                color: balanceColor,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: transactions.isEmpty
                    ? Center(
                        child: Text(
                          'No entries yet for $contact',
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.symmetric(horizontal: Responsive.padding(context)),
                        itemCount: transactions.length,
                        itemBuilder: (context, index) {
                          final tx = transactions[index];
                          return Stack(
                            children: [
                              TransactionTile(
                                transaction: tx,
                                onTap: () => _editTransaction(context, tx),
                              ),
                              if (!tx.countsAsCash)
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppTheme.textColor.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      'Ledger only',
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
