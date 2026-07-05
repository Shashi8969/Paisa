// ─────────────────────────────────────────────────────────────────────────────
// models/customer_model.dart
// ─────────────────────────────────────────────────────────────────────────────
class CustomerModel {
  final String id;
  final String name;
  final String phone;
  final String avatarColor; // hex string like '#818CF8'
  final double totalGiven;
  final double totalReceived;
  final DateTime addedAt;
  final DateTime? lastTransactionAt;

  const CustomerModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.avatarColor,
    this.totalGiven = 0,
    this.totalReceived = 0,
    required this.addedAt,
    this.lastTransactionAt,
  });

  // Positive = customer owes you (you gave more than received)
  // Negative = you owe customer
  double get netBalance => totalReceived - totalGiven;

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  factory CustomerModel.fromMap(Map<String, dynamic> map, String id) {
    return CustomerModel(
      id: id,
      name: map['name'] ?? '',
      phone: map['phone'] ?? '',
      avatarColor: map['avatarColor'] ?? '#818CF8',
      totalGiven: (map['totalGiven'] ?? 0).toDouble(),
      totalReceived: (map['totalReceived'] ?? 0).toDouble(),
      addedAt: (map['addedAt'] as dynamic)?.toDate() ?? DateTime.now(),
      lastTransactionAt: (map['lastTransactionAt'] as dynamic)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'phone': phone,
    'avatarColor': avatarColor,
    'totalGiven': totalGiven,
    'totalReceived': totalReceived,
    'addedAt': addedAt,
    'lastTransactionAt': lastTransactionAt,
  };

  CustomerModel copyWith({
    double? totalGiven,
    double? totalReceived,
    DateTime? lastTransactionAt,
  }) {
    return CustomerModel(
      id: id,
      name: name,
      phone: phone,
      avatarColor: avatarColor,
      totalGiven: totalGiven ?? this.totalGiven,
      totalReceived: totalReceived ?? this.totalReceived,
      addedAt: addedAt,
      lastTransactionAt: lastTransactionAt ?? this.lastTransactionAt,
    );
  }
}


// ─────────────────────────────────────────────────────────────────────────────
// models/transaction_model.dart
// ─────────────────────────────────────────────────────────────────────────────
enum TransactionType { gave, got }

class TransactionModel {
  final String id;
  final String customerId;
  final String customerName;
  final TransactionType type;
  final double amount;
  final String note;
  final DateTime date;
  final String? photoUrl;
  final DateTime createdAt;

  const TransactionModel({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.type,
    required this.amount,
    this.note = '',
    required this.date,
    this.photoUrl,
    required this.createdAt,
  });

  // For display — positive if "got", negative if "gave"
  double get signedAmount => type == TransactionType.got ? amount : -amount;

  bool get isCredit => type == TransactionType.got;

  factory TransactionModel.fromMap(Map<String, dynamic> map, String id) {
    return TransactionModel(
      id: id,
      customerId: map['customerId'] ?? '',
      customerName: map['customerName'] ?? '',
      type: map['type'] == 'got' ? TransactionType.got : TransactionType.gave,
      amount: (map['amount'] ?? 0).toDouble(),
      note: map['note'] ?? '',
      date: (map['date'] as dynamic)?.toDate() ?? DateTime.now(),
      photoUrl: map['photoUrl'],
      createdAt: (map['createdAt'] as dynamic)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'customerId': customerId,
    'customerName': customerName,
    'type': type == TransactionType.got ? 'got' : 'gave',
    'amount': amount,
    'note': note,
    'date': date,
    'photoUrl': photoUrl,
    'createdAt': createdAt,
  };
}


// ─────────────────────────────────────────────────────────────────────────────
// models/summary_model.dart
// ─────────────────────────────────────────────────────────────────────────────
class MonthlySummary {
  final int year;
  final int month;
  final double totalGiven;
  final double totalReceived;
  final int txnCount;

  const MonthlySummary({
    required this.year,
    required this.month,
    required this.totalGiven,
    required this.totalReceived,
    required this.txnCount,
  });

  double get netBalance => totalReceived - totalGiven;

  String get monthKey => '$year-${month.toString().padLeft(2, '0')}';
}
