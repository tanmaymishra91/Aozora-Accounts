class Transaction {
  final String id;
  final String date;
  final String description;
  final double amount;
  final String accountId;
  final String type; // Debit or Credit

  Transaction({
    required this.id,
    required this.date,
    required this.description,
    required this.amount,
    required this.accountId,
    required this.type,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date,
      'description': description,
      'amount': amount,
      'accountId': accountId,
      'type': type,
    };
  }

  factory Transaction.fromMap(Map<String, dynamic> map) {
    return Transaction(
      id: map['id'],
      date: map['date'],
      description: map['description'],
      amount: map['amount'],
      accountId: map['accountId'],
      type: map['type'],
    );
  }
}
