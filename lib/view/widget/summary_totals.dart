import 'package:flutter/material.dart';

import '../../util/number_util.dart';

class SummaryTotals extends StatelessWidget {
  const SummaryTotals({
    super.key,
    required this.currency,
    required this.totals,
    this.valuesVisible = true,
  });

  final String currency;
  final List<(String, double)> totals;
  final bool valuesVisible;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle? labelStyle = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool wide = constraints.maxWidth >=
            MediaQuery.textScalerOf(context).scale(140.0 * totals.length);
        final List<Widget> metrics = totals.map(((String, double) total) {
          final Widget label = Text(total.$1, style: labelStyle);
          final Widget value = Text(
            valuesVisible
                ? '$currency ${amountFormatter(total.$2)}'
                : '$currency ••••••',
            style: theme.textTheme.titleSmall,
            textAlign: wide ? TextAlign.start : TextAlign.end,
          );
          if (wide) {
            return Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[label, const SizedBox(height: 4), value],
              ),
            );
          }
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: <Widget>[
                Expanded(child: label),
                const SizedBox(width: 12),
                Expanded(flex: 2, child: value),
              ],
            ),
          );
        }).toList();
        return wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: metrics,
              )
            : Column(children: metrics);
      },
    );
  }
}
