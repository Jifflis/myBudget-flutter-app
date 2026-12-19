import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mybudget/util/app_logger.dart';

import '../../backup/backup_repository.dart';
import '../../controller/initial_controller.dart';
import 'template_screen.dart';

class BackupScreen extends TemplateScreen {
  @override
  Widget get title => const Text('Backup and restore');

  @override
  Widget getLeading(BuildContext context) => const BackButton();

  @override
  Widget buildBody(BuildContext context) => const _BackupActions();
}

class _BackupActions extends StatefulWidget {
  const _BackupActions();

  @override
  State<_BackupActions> createState() => _BackupActionsState();
}

class _BackupActionsState extends State<_BackupActions> {
  final BackupRepository _repository = BackupRepository();
  late Future<bool> _hasRecovery = _checkRecovery();
  bool _busy = false;

  Future<bool> _checkRecovery() => AppLogger.load(
        'Recovery copy availability check failed',
        _repository.hasRecovery,
      );

  Future<void> _run(
    Future<void> Function() action, {
    required String errorMessage,
  }) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      await action();
    } on FormatException catch (error) {
      AppLogger.error('Backup operation rejected');
      _showMessage(error.message);
    } catch (_) {
      AppLogger.error('Backup operation failed');
      _showMessage(errorMessage);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _hasRecovery = _checkRecovery();
        });
      }
    }
  }

  void _showMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  Future<void> _save(BudgetBackup backup, {required bool recovery}) async {
    AppLogger.info('Export backup file');
    final Uint8List bytes = backup.encode();
    if (bytes.length > BackupRepository.maxBytes) {
      throw const FormatException('This backup exceeds the 32 MiB file limit.');
    }
    final String timestamp = DateFormat('yyyyMMdd-HHmmss').format(
      backup.createdAt.toLocal(),
    );
    final String? selected = await FilePicker.platform.saveFile(
      fileName: 'my-budget-${recovery ? 'recovery' : 'backup'}-$timestamp.json',
      type: FileType.custom,
      allowedExtensions: const <String>['json'],
      bytes: bytes,
    );
    if (selected != null) {
      AppLogger.info('Backup exported', action: 'export_backup');
      _showMessage('Backup saved.');
    }
  }

  Future<void> _choose() async {
    AppLogger.info('Choose backup file');
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const <String>['json'],
    );
    final String? path = result?.files.single.path;
    if (path != null) {
      await _preview(await _repository.read(File(path)));
    }
  }

  Future<void> _preview(BudgetBackup backup) async {
    AppLogger.info('Review backup restore');
    if (!mounted) {
      return;
    }
    final bool? accepted = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Replace local data?'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(DateFormat.yMMMd()
                  .add_jm()
                  .format(backup.createdAt.toLocal())),
              const SizedBox(height: 12),
              Text('Budget records  ${backup.budgets}'),
              Text('Transactions  ${backup.transactions}'),
              Text('Recurring bills  ${backup.bills}'),
              Text('Bill installments  ${backup.installments}'),
              const SizedBox(height: 12),
              const Text(
                'This replaces the budgets, transactions, bills, and portable '
                'settings on this device. A recovery copy will be saved first.',
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Replace local data'),
          ),
        ],
      ),
    );
    if (accepted != true) {
      return;
    }

    AppLogger.info('Restore budget data from backup');
    await _repository.restore(backup);
    try {
      await InitialController().reloadAfterRestore();
      _showMessage('Backup restored. A recovery copy is available.');
    } catch (_) {
      AppLogger.error('Reload after backup restore failed');
      _showMessage('Backup restored. Reopen My Budgeter to reload your data.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 4, 4, 16),
            child: Text(
              'Backup files contain unencrypted financial records. '
              'Save them somewhere you trust.',
            ),
          ),
          if (_busy) const LinearProgressIndicator(),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.save_alt),
                  title: const Text('Export backup'),
                  onTap: _busy
                      ? null
                      : () => _run(
                            () async => _save(await _repository.export(),
                                recovery: false),
                            errorMessage: 'Could not save the backup.',
                          ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.upload_file_outlined),
                  title: const Text('Choose backup to restore'),
                  onTap: _busy
                      ? null
                      : () => _run(
                            _choose,
                            errorMessage:
                                'Could not restore the backup. Existing data was kept.',
                          ),
                ),
              ],
            ),
          ),
          FutureBuilder<bool>(
            future: _hasRecovery,
            builder: (BuildContext context, AsyncSnapshot<bool> snapshot) {
              if (snapshot.data != true) {
                return const SizedBox.shrink();
              }
              return Card(
                margin: const EdgeInsets.only(top: 16),
                child: Column(
                  children: <Widget>[
                    ListTile(
                      leading: const Icon(Icons.history),
                      title: const Text('Restore latest recovery copy'),
                      onTap: _busy
                          ? null
                          : () => _run(
                                () async =>
                                    _preview(await _repository.readRecovery()),
                                errorMessage:
                                    'Could not restore the recovery copy. Existing data was kept.',
                              ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.save_alt),
                      title: const Text('Export latest recovery copy'),
                      onTap: _busy
                          ? null
                          : () => _run(
                                () async => _save(
                                    await _repository.readRecovery(),
                                    recovery: true),
                                errorMessage:
                                    'Could not save the recovery copy.',
                              ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
