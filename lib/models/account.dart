enum AccountType {
  asset,      // Normal balance: Debit
  liability,  // Normal balance: Credit
  equity,     // Normal balance: Credit
  revenue,    // Normal balance: Credit
  expense,    // Normal balance: Debit
}

class Account {
  final String id;
  final String code; // e.g., '1010' for Cash
  final String name; // e.g., 'Cash at Bank'
  final AccountType type;
  final String? parentAccountId;
  final String companyId;

  Account({
    required this.id,
    required this.code,
    required this.name,
    required this.type,
    this.parentAccountId,
    required this.companyId,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'code': code,
      'name': name,
      'type': type.name,
      'parentAccountId': parentAccountId,
      'companyId': companyId,
    };
  }

  factory Account.fromJson(Map<String, dynamic> json) {
    return Account(
      id: json['id'] ?? '',
      code: json['code'] ?? '',
      name: json['name'] ?? '',
      type: AccountType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => AccountType.asset,
      ),
      parentAccountId: json['parentAccountId'],
      companyId: json['companyId'] ?? '',
    );
  }
}
