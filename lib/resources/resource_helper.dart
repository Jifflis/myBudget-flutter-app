import 'package:mybudget/model/transaction.dart';

import '../model/budget_cycle.dart';
import '../constant/db_keys.dart';
import '../model/account.dart';
import '../model/currency.dart';
import '../model/monthly_summary.dart';
import '../model/settings.dart';
import '../model/user.dart';
import 'local_provider.dart';
import 'recurring_installment_migration.dart';
import 'resource_definition.dart';

class ResourceHelper {
  String tag = 'resource_helper';

  static final List<ResourceDefinition> _resources = <ResourceDefinition>[
    ResourceDefinition(
      type: Transaction,
      builder: (
        Map<String, dynamic> json,
        LocalProvider localProvider,
      ) async {
        final Account? account = await localProvider.get<Account>(
          where: '${DBKey.ACCOUNT_ID}=?',
          whereArgs: <dynamic>[
            json[DBKey.ACCOUNT_ID],
          ],
        );
        final bool isBillPayment = (await localProvider.db.query(
          installmentPaymentsTable,
          columns: <String>['transaction_id'],
          where: 'transaction_id = ? AND reversed_at IS NULL',
          whereArgs: <Object?>[json[DBKey.TRANSACTION_ID]],
          limit: 1,
        ))
            .isNotEmpty;
        return Transaction(
          transactionID: '',
          userID: '',
          accountID: '',
          title: '',
          remarks: null,
          amount: 0,
          transactionType: '',
          account: account,
          isBillPayment: isBillPayment,
          json: json,
        );
      },
      name: DBKey.TRANSACTION,
      toMap: (Transaction transaction) => transaction.toJson(),
    ),
    ResourceDefinition(
      type: Account,
      builder: (Map<String, dynamic> json, LocalProvider _) =>
          _buildAccount(json),
      name: DBKey.ACCOUNT,
      toMap: (Account account) => account.toJson(),
    ),
    ResourceDefinition(
      type: Settings,
      builder: (
        Map<String, dynamic> json,
        LocalProvider localProvider,
      ) async {
        final User? user = await localProvider.get<User>(
          where: '${DBKey.USER_ID} =?',
          whereArgs: <String>[json[DBKey.USER_ID]],
        );

        final Settings settings = Settings(json: json);
        settings.user = user;
        settings.currency = Currency(
          currencyID: json[DBKey.CURRENCY_ID],
          name: json[DBKey.CURRENCY_ID],
        );
        return settings;
      },
      name: DBKey.SETTINGS,
      toMap: (Settings settings) => settings.toJson(),
    ),
    ResourceDefinition(
      type: User,
      builder: (
        Map<String, dynamic> json,
        LocalProvider localProvider,
      ) =>
          User(json: json),
      name: DBKey.USER,
      toMap: (User user) => user.toJson(),
    ),
    ResourceDefinition(
      type: Currency,
      builder: (
        Map<String, dynamic> json,
        LocalProvider localProvider,
      ) =>
          Currency(json: json),
      name: DBKey.CURRENCY,
      toMap: (Currency currency) => currency.toJson(),
    ),
    ResourceDefinition(
      type: MonthlySummary,
      builder: (
        Map<String, dynamic> json,
        LocalProvider localProvider,
      ) async {
        final MonthlySummary summary = MonthlySummary(json: json);
        final String periodId = json[DBKey.MONTHLY_SUMMARY_ID] ??
            budgetCycles.at(DateTime.now()).id;
        final BudgetPeriod period = budgetCycles.fromId(periodId);
        final List<Map<String, Object?>> accounts =
            await localProvider.db.rawQuery(
          """
          SELECT a.*
          FROM ${DBKey.ACCOUNT} AS a
          LEFT JOIN ${DBKey.TRANSACTION} AS t
            ON t.${DBKey.ACCOUNT_ID} = a.${DBKey.ACCOUNT_ID}
          WHERE a.${DBKey.MONTHLY_SUMMARY_ID} = ?
            AND (a.${DBKey.ACCOUNT_INACTIVE} = 0 OR EXISTS (
              SELECT 1 FROM ${DBKey.ACCOUNT} AS related
              JOIN ${DBKey.TRANSACTION} AS entry
                ON entry.${DBKey.ACCOUNT_ID} = related.${DBKey.ACCOUNT_ID}
              WHERE COALESCE(related.${DBKey.BUDGET_SERIES_ID}, related.${DBKey.ACCOUNT_ID})
                  = COALESCE(a.${DBKey.BUDGET_SERIES_ID}, a.${DBKey.ACCOUNT_ID})
                AND COALESCE(NULLIF(entry.${DBKey.TRANSACTION_DATE}, ''), entry.${DBKey.UPDATED_AT}) >= ?
                AND COALESCE(NULLIF(entry.${DBKey.TRANSACTION_DATE}, ''), entry.${DBKey.UPDATED_AT}) < ?
            ))
          GROUP BY a.id
          ORDER BY a.${DBKey.ACCOUNT_INACTIVE}, MAX(
            COALESCE(a.${DBKey.CREATED_AT}, ''),
            COALESCE(MAX(t.${DBKey.CREATED_AT}), '')
          ) DESC, a.id DESC
          """,
          <String>[
            periodId,
            budgetDateKey(period.start),
            budgetDateKey(period.end),
          ],
        );
        summary.accountList = accounts.map(_buildAccount).toList();
        return summary;
      },
      name: DBKey.MONTHLY_SUMMARY,
      toMap: (MonthlySummary summary) => summary.toJson(),
    ),
  ];

  static Account _buildAccount(Map<String, dynamic> json) =>
      Account(json: json, accountId: '', summaryId: '', userId: '', title: '');

  static ResourceDefinition get<T>() => _resources
      .singleWhere((ResourceDefinition resource) => resource.type == T);
}
