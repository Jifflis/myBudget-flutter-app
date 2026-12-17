import 'dart:convert';

import 'package:intl/intl.dart';
import 'package:meta/meta.dart';

import '../constant/db_keys.dart';
import 'account.dart';
import 'base_model.dart';
import 'transaction_labels.dart';

class Transaction extends BaseModel {
  Transaction({
    required this.transactionID,
    required this.userID,
    required this.accountID,
    required this.remarks,
    required this.amount,
    required this.transactionType,
    this.category,
    this.tags = const <String>[],
    this.date,
    this.title,
    this.account,
    this.isBillPayment = false,
    DateTime? createdAt,
    DateTime? updatedAT,
    Map<String, dynamic>? json,
    List<String>? notIncludeInMapping,
  }) : super(
          notIncludeInMapping: notIncludeInMapping,
          json: json,
          createdAt: createdAt,
          updatedAT: updatedAT,
        );

  final bool isBillPayment;
  String transactionID;
  String? title;
  String userID;
  String accountID;
  String? remarks;
  String? category;
  List<String> tags;
  String transactionType;
  DateTime? date;
  double amount;
  Account? account;

  @override
  void fromJson(Map<String, dynamic> json) {
    transactionID = json[DBKey.TRANSACTION_ID];
    userID = json[DBKey.USER_ID];
    accountID = json[DBKey.ACCOUNT_ID];
    remarks = json[DBKey.REMARKS]?.toString();
    category = transactionCategory(json[DBKey.CATEGORY] as String?);
    tags = decodeTransactionTags(json[DBKey.TAGS] as String?);
    amount = json[DBKey.AMOUNT];
    createdAt = DateTime.parse(json[DBKey.CREATED_AT]);
    updatedAT = DateTime.parse(json[DBKey.UPDATED_AT]);

    //set transaction type
    if (json[DBKey.TRANSACTION_TYPE] == null ||
        json[DBKey.TRANSACTION_TYPE].toString().isEmpty) {
      transactionType = 'expense';
    } else {
      transactionType = json[DBKey.TRANSACTION_TYPE];
    }

    //set transaction date
    if (json[DBKey.TRANSACTION_DATE] == null ||
        json[DBKey.TRANSACTION_DATE].toString().isEmpty) {
      date = updatedAT;
    } else {
      date = DateTime.parse(json[DBKey.TRANSACTION_DATE]);
    }
  }

  @override
  Map<String, dynamic> toJson() {
    final DateTime dateNow = DateTime.now();

    final Map<String, dynamic> map = <String, dynamic>{};
    map[DBKey.TRANSACTION_ID] = transactionID;
    map[DBKey.USER_ID] = userID;
    map[DBKey.ACCOUNT_ID] = accountID;
    map[DBKey.REMARKS] = remarks;
    map[DBKey.CATEGORY] = transactionCategory(category);
    map[DBKey.TAGS] = tags.isEmpty ? null : jsonEncode(transactionTags(tags));
    map[DBKey.AMOUNT] = amount;
    map[DBKey.TRANSACTION_TYPE] = transactionType;
    map[DBKey.CREATED_AT] =
        DateFormat('yyyy-MM-dd HH:mm:ss').format(createdAt ?? dateNow);
    map[DBKey.UPDATED_AT] =
        DateFormat('yyyy-MM-dd HH:mm:ss').format(updatedAT ?? dateNow);
    map[DBKey.TRANSACTION_DATE] =
        DateFormat('yyyy-MM-dd HH:mm:ss').format(date ?? dateNow);
    return map;
  }
}
