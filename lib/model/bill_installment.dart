import 'recurring_bill.dart';

class BillInstallment {
  const BillInstallment({
    required this.bill,
    required this.dueDate,
    required this.amount,
    this.paid = false,
    this.paidAmount,
    this.paymentDate,
  });

  final RecurringBill bill;
  final DateTime dueDate;
  final double amount;
  final bool paid;
  final double? paidAmount;
  final DateTime? paymentDate;
}
