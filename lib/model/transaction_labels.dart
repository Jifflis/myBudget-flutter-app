import 'dart:convert';

import 'transaction.dart';

String? transactionCategory(String? value) {
  final String label = value?.trim() ?? '';
  return label.isEmpty ? null : label;
}

List<String> transactionTags(Iterable<String> values) {
  final Map<String, String> labels = <String, String>{};
  for (final String value in values) {
    final String tag = value.trim();
    if (tag.isNotEmpty) {
      labels.putIfAbsent(tag.toLowerCase(), () => tag);
    }
  }
  return labels.values.toList();
}

List<String> decodeTransactionTags(String? storedTags) {
  if (storedTags == null) {
    return const <String>[];
  }
  final Object? decoded = jsonDecode(storedTags);
  if (decoded is! List<dynamic> || decoded.any((value) => value is! String)) {
    throw const FormatException('Invalid transaction tags.');
  }
  return transactionTags(decoded.cast<String>());
}

typedef TransactionLabel = ({String? name, bool tag});

String _labelKey(String value) => value.toLowerCase();

bool matchesTransactionLabel(Transaction entry, TransactionLabel filter) {
  final String? name = filter.name;
  if (name == null) {
    return entry.category == null;
  }
  return filter.tag
      ? entry.tags.any((String tag) => _labelKey(tag) == name)
      : entry.category?.toLowerCase() == name;
}

Map<TransactionLabel, String> transactionLabelOptions(
  Iterable<Transaction> entries,
) {
  final Map<TransactionLabel, String> labels = <TransactionLabel, String>{};
  for (final Transaction entry in entries) {
    final String? category = entry.category;
    labels.putIfAbsent(
      (name: category?.toLowerCase(), tag: false),
      () => category ?? 'Uncategorized',
    );
    for (final String tag in entry.tags) {
      labels.putIfAbsent((name: tag.toLowerCase(), tag: true), () => tag);
    }
  }
  return Map<TransactionLabel, String>.fromEntries(
    labels.entries.toList()
      ..sort((a, b) {
        if (a.key.tag != b.key.tag) {
          return a.key.tag ? 1 : -1;
        }
        return a.value.toLowerCase().compareTo(b.value.toLowerCase());
      }),
  );
}
