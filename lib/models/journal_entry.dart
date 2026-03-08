class JournalLine {
  final String accountId;
  final String accountName;
  final int debitCents;  // Using integers to avoid floating point errors
  final int creditCents;

  JournalLine({
    required this.accountId,
    required this.accountName,
    this.debitCents = 0,
    this.creditCents = 0,
  });

  Map<String, dynamic> toJson() {
    return {
      'accountId': accountId,
      'accountName': accountName,
      'debitCents': debitCents,
      'creditCents': creditCents,
    };
  }

  factory JournalLine.fromJson(Map<String, dynamic> json) {
    return JournalLine(
      accountId: json['accountId'] ?? '',
      accountName: json['accountName'] ?? '',
      debitCents: json['debitCents'] ?? 0,
      creditCents: json['creditCents'] ?? 0,
    );
  }
}

class JournalEntry {
  final String id;
  final String companyId;
  final DateTime date;
  final String description;
  final List<JournalLine> lines;
  final String? reference; // e.g., Invoice ID or Bill ID

  JournalEntry({
    required this.id,
    required this.companyId,
    required this.date,
    required this.description,
    required this.lines,
    this.reference,
  });

  bool get isBalanced {
    int totalDebit = lines.fold(0, (sum, item) => sum + item.debitCents);
    int totalCredit = lines.fold(0, (sum, item) => sum + item.creditCents);
    return totalDebit == totalCredit;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'companyId': companyId,
      'date': date.toIso8601String(),
      'description': description,
      'reference': reference,
      'lines': lines.map((l) => l.toJson()).toList(),
    };
  }

  factory JournalEntry.fromJson(Map<String, dynamic> json) {
    return JournalEntry(
      id: json['id'] ?? '',
      companyId: json['companyId'] ?? '',
      date: DateTime.parse(json['date']),
      description: json['description'] ?? '',
      reference: json['reference'],
      lines: (json['lines'] as List? ?? [])
          .map((l) => JournalLine.fromJson(l))
          .toList(),
    );
  }
}
