import 'package:flutter/material.dart';

import '../../constant/currency_names.dart';
import '../../model/currency.dart';
import '../screen/template_screen.dart';

class CurrencyPicker extends StatelessWidget {
  const CurrencyPicker({
    super.key,
    required this.currencies,
    required this.selected,
    required this.onChanged,
  });

  final List<Currency> currencies;
  final Currency selected;
  final ValueChanged<Currency>? onChanged;

  Future<void> _chooseCurrency(BuildContext context) async {
    final Currency? choice =
        await Navigator.of(context, rootNavigator: true).push<Currency>(
      MaterialPageRoute<Currency>(
        settings: const RouteSettings(name: '/choose_currency'),
        builder: (_) => _CurrencySearchScreen(
          currencies: currencies,
          selected: selected,
        ),
      ),
    );
    if (choice != null && context.mounted) {
      onChanged?.call(choice);
    }
  }

  @override
  Widget build(BuildContext context) => OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        onPressed: onChanged == null ? null : () => _chooseCurrency(context),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Currency',
                      style: Theme.of(context).textTheme.labelMedium),
                  Text(selected.name),
                ],
              ),
            ),
            const SizedBox(width: 12),
            const Icon(Icons.expand_more),
          ],
        ),
      );
}

class _CurrencySearchScreen extends TemplateScreen {
  _CurrencySearchScreen({required this.currencies, required this.selected});

  final List<Currency> currencies;
  final Currency selected;

  @override
  Widget get title => const Text('Choose currency');

  @override
  Widget getLeading(BuildContext context) => const BackButton();

  @override
  Widget buildBody(BuildContext context) =>
      _CurrencySearchList(currencies: currencies, selected: selected);
}

class _CurrencySearchList extends StatefulWidget {
  const _CurrencySearchList({
    required this.currencies,
    required this.selected,
  });

  final List<Currency> currencies;
  final Currency selected;

  @override
  State<_CurrencySearchList> createState() => _CurrencySearchListState();
}

class _CurrencySearchListState extends State<_CurrencySearchList> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _displayName(Currency currency) =>
      currencyNames[currency.name] ?? currency.name;

  @override
  Widget build(BuildContext context) {
    final String query = _search.text.trim().toLowerCase();
    final Set<(String, String)> seen = <(String, String)>{};
    final List<Currency> matches = widget.currencies.where((Currency currency) {
      return seen.add((currency.currencyID, currency.name)) &&
          (_displayName(currency).toLowerCase().contains(query) ||
              currency.name.toLowerCase().contains(query) ||
              currency.currencyID.toLowerCase().contains(query));
    }).toList();

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: TextField(
            controller: _search,
            autofocus: true,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: 'Search currencies',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(_search.clear),
                    ),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        Expanded(
          child: matches.isEmpty
              ? const Center(child: Text('No matching currencies.'))
              : ListView.builder(
                  key: ValueKey<String>(query),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  itemCount: matches.length,
                  itemBuilder: (BuildContext context, int index) {
                    final Currency currency = matches[index];
                    final bool selected =
                        currency.currencyID == widget.selected.currencyID &&
                            currency.name == widget.selected.name;
                    final String name = _displayName(currency);
                    return ListTile(
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 20),
                      title: Text(name),
                      subtitle:
                          currency.name == name ? null : Text(currency.name),
                      selected: selected,
                      trailing: selected ? const Icon(Icons.check) : null,
                      onTap: () => Navigator.pop(context, currency),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
