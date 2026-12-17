import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mybudget/util/app_logger.dart';

import '../../model/account.dart';

class BudgetAlertFields extends StatelessWidget {
  const BudgetAlertFields({
    super.key,
    required this.enabled,
    required this.onChanged,
    required this.percentController,
  });

  final bool enabled;
  final ValueChanged<bool> onChanged;
  final TextEditingController percentController;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Spending alerts'),
            subtitle: const Text(
                'Show a warning as spending approaches this budget.'),
            value: enabled,
            onChanged: onChanged,
          ),
          if (enabled)
            TextFormField(
              controller: percentController,
              keyboardType: TextInputType.number,
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(3),
              ],
              decoration: const InputDecoration(
                labelText: 'Warn at',
                suffixText: '% spent',
              ),
              validator: (String? value) {
                final int? percent = int.tryParse(value ?? '');
                return percent == null || percent < 1 || percent > 100
                    ? 'Enter a percentage from 1 to 100.'
                    : null;
              },
            ),
        ],
      );
}

class BudgetAlertDialog extends StatefulWidget {
  const BudgetAlertDialog({
    super.key,
    required this.account,
    required this.save,
  });

  final Account account;
  final Future<bool> Function(int?) save;

  @override
  State<BudgetAlertDialog> createState() => _BudgetAlertDialogState();
}

class _BudgetAlertDialogState extends State<BudgetAlertDialog> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  late final TextEditingController _percent = TextEditingController(
    text: '${widget.account.budgetAlertPercent ?? Account.defaultAlertPercent}',
  );
  late bool _enabled = widget.account.budgetAlertPercent != null;
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final bool saved = await widget.save(
        _enabled ? int.parse(_percent.text) : null,
      );
      if (!mounted) {
        return;
      }
      if (saved && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context);
      } else if (!saved) {
        setState(
            () => _error = 'This account is no longer in the current cycle.');
      }
    } catch (_) {
      AppLogger.error('Could not save account spending alert');
      if (mounted) {
        setState(() => _error = 'Could not save the alert. Try again.');
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        title: Text('Spending alert for ${widget.account.title}'),
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              IgnorePointer(
                ignoring: _saving,
                child: BudgetAlertFields(
                  enabled: _enabled,
                  onChanged: (bool enabled) =>
                      setState(() => _enabled = enabled),
                  percentController: _percent,
                ),
              ),
              if (_error != null) Text(_error!),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving…' : 'Save'),
          ),
        ],
      );

  @override
  void dispose() {
    _percent.dispose();
    super.dispose();
  }
}
