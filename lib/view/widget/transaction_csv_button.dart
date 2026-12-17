import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mybudget/util/app_logger.dart';

import '../../export/transaction_csv.dart';
import '../../model/transaction.dart';

class TransactionCsvButton extends StatefulWidget {
  const TransactionCsvButton({
    super.key,
    required this.loadEntries,
    required this.currency,
    required this.fileName,
  });

  final FutureOr<List<Transaction>> Function() loadEntries;
  final String currency;
  final String fileName;

  @override
  State<TransactionCsvButton> createState() => _TransactionCsvButtonState();
}

class _TransactionCsvButtonState extends State<TransactionCsvButton> {
  bool _saving = false;

  Future<void> _export() async {
    AppLogger.info('Export budget transactions CSV');
    if (_saving) return;
    setState(() => _saving = true);
    final String fileName = widget.fileName;
    final String currency = widget.currency;
    try {
      final List<Transaction> entries = await widget.loadEntries();
      if (!mounted) return;

      if (entries.isEmpty) {
        _showMessage('No transactions to export.');
        return;
      }
      final TransactionCsv csv =
          TransactionCsv.fromEntries(entries, currency: currency);
      final String? path = await csv.save(fileName: fileName);
      if (path != null) {
        _showMessage('CSV saved.');
      }
    } catch (_) {
      AppLogger.error('Budget CSV export failed');
      _showMessage('Could not save the CSV. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Export CSV',
        icon: _saving
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.download_outlined),
        onPressed: _saving ? null : _export,
      );
}
