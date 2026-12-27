import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/transaction_record.dart';
import '../providers/finance_provider.dart';
import '../utils/responsive.dart';
import '../utils/theme.dart';
import 'add_transaction_page.dart';
import 'add_ledger_entry_page.dart';
import 'widgets/transaction_tile.dart';

class ContactLedgerDetailPage extends StatelessWidget {
  final String contact;

  const ContactLedgerDetailPage({super.key, required this.contact});

  Future<void> _editTransaction(
      BuildContext context, TransactionRecord transaction) async {
    await Navigator.of(context).push<TransactionEditResult>(
      MaterialPageRoute(
        builder: (context) =>
            AddTransactionPage(existingTransaction: transaction),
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
            ? AppTheme.incomeColor
            : (balance < 0 ? AppTheme.errorColor : AppTheme.textColor);
        final balanceLabel =
            balance > 0 ? 'Owes you' : (balance < 0 ? 'You owe' : 'Settled');

        return Scaffold(
          appBar: AppBar(
            title: Text(contact),
            backgroundColor: AppTheme.accentColor,
            foregroundColor: AppTheme.primaryColor,
          ),
          floatingActionButton: FloatingActionButton.extended(
            tooltip: 'Add ledger entry for $contact',
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => AddLedgerEntryPage(initialContact: contact),
              ),
            ),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add entry'),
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
                        Text(balanceLabel,
                            style: Theme.of(context).textTheme.titleMedium),
                        Text(
                          NumberFormat.currency(
                            symbol: 'Rs. ',
                            locale: 'en_PK',
                            decimalDigits: 0,
                          ).format(balance.abs()),
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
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
                        padding: EdgeInsets.fromLTRB(
                          Responsive.padding(context),
                          0,
                          Responsive.padding(context),
                          88,
                        ),
                        itemCount: transactions.length,
                        itemBuilder: (context, index) {
                          final tx = transactions[index];
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Padding(
                                padding: EdgeInsets.only(
                                  left: Responsive.padding(context) / 2,
                                ),
                                child: SizedBox(
                                  width: 18,
                                  child: Tooltip(
                                    message: tx.countsAsCash
                                        ? 'Cash transaction'
                                        : 'Ledger only',
                                    child: Icon(
                                      tx.countsAsCash
                                          ? Icons.payments_outlined
                                          : Icons.receipt_long,
                                      size: 16,
                                      color: tx.countsAsCash
                                          ? (tx.isIncome
                                              ? AppTheme.incomeColor
                                              : AppTheme.errorColor)
                                          : AppTheme.textColor
                                              .withValues(alpha: 0.55),
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: TransactionTile(
                                  transaction: tx,
                                  onTap: () => _editTransaction(context, tx),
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
