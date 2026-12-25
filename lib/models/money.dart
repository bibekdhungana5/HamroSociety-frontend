import 'json.dart';

const feeFrequencies = ['MONTHLY', 'QUARTERLY', 'YEARLY', 'ONE_TIME'];
const paymentMethods = ['CASH', 'ESEWA', 'KHALTI', 'BANK_TRANSFER', 'CHEQUE'];

/// FEE, DONATION and GRANT are income only, so the backend refuses them here.
const expenseCategories = [
  'MAINTENANCE', 'UTILITIES', 'SANITATION', 'SECURITY', 'EVENT', 'INFRASTRUCTURE', 'SALARY', 'RENT', 'FINE', 'OTHER', //
];

class FeeType {
  final String id;
  final String name;
  final String? description;
  final double amount;
  final String frequency;
  final bool active;

  FeeType.fromJson(Json json)
      : id = json['id'],
        name = json['name'],
        description = json['description'],
        amount = toMoney(json['amount']),
        frequency = json['frequency'],
        active = json['active'];
}

class Invoice {
  final String id;
  final String householdId;
  final String householdNo;
  final String feeName;
  final DateTime? periodStart;
  final DateTime? periodEnd;
  final double amountDue;
  final double amountPaid;
  final double amountLeft;
  final DateTime? dueDate;
  final String status;

  bool get isOpen => status != 'PAID' && status != 'WAIVED';

  Invoice.fromJson(Json json)
      : id = json['id'],
        householdId = json['householdId'],
        householdNo = json['householdNo'],
        feeName = json['feeName'],
        periodStart = toDate(json['periodStart']),
        periodEnd = toDate(json['periodEnd']),
        amountDue = toMoney(json['amountDue']),
        amountPaid = toMoney(json['amountPaid']),
        amountLeft = toMoney(json['amountLeft']),
        dueDate = toDate(json['dueDate']),
        status = json['status'];
}

class Payment {
  final String id;
  final String receiptNo;
  final String invoiceId;
  final String householdNo;
  final String feeName;
  final double amount;
  final String method;
  final String? transactionRef;
  final DateTime? paidAt;
  final String? receivedBy;

  Payment.fromJson(Json json)
      : id = json['id'],
        receiptNo = json['receiptNo'],
        invoiceId = json['invoiceId'],
        householdNo = json['householdNo'],
        feeName = json['feeName'],
        amount = toMoney(json['amount']),
        method = json['method'],
        transactionRef = json['transactionRef'],
        paidAt = toDate(json['paidAt']),
        receivedBy = json['receivedBy'];
}

class Fund {
  final String id;
  final String name;
  final String? description;
  final double balance;
  final bool active;

  Fund.fromJson(Json json)
      : id = json['id'],
        name = json['name'],
        description = json['description'],
        balance = toMoney(json['balance']),
        active = json['active'];
}

class CategoryTotal {
  final String type;
  final String category;
  final double total;

  CategoryTotal.fromJson(Json json)
      : type = json['type'],
        category = json['category'],
        total = toMoney(json['total']);
}

class FundSummary {
  final double totalBalance;
  final double totalIncome;
  final double totalExpense;
  final List<CategoryTotal> categories;

  FundSummary.fromJson(Json json)
      : totalBalance = toMoney(json['totalBalance']),
        totalIncome = toMoney(json['totalIncome']),
        totalExpense = toMoney(json['totalExpense']),
        categories = toList(json['categories'], CategoryTotal.fromJson);
}

class MoneyTransaction {
  final String id;
  final String fundName;
  final String type;
  final String category;
  final double amount;
  final DateTime? date;
  final String? description;
  final String? vendorName;
  final String approvalStatus;
  final String? recordedBy;
  final String? approvedBy;

  bool get isIncome => type == 'INCOME';

  MoneyTransaction.fromJson(Json json)
      : id = json['id'],
        fundName = json['fundName'],
        type = json['type'],
        category = json['category'],
        amount = toMoney(json['amount']),
        date = toDate(json['date']),
        description = json['description'],
        vendorName = json['vendorName'],
        approvalStatus = json['approvalStatus'],
        recordedBy = json['recordedBy'],
        approvedBy = json['approvedBy'];
}
