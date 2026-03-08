class InvoiceItem {
  final String name;
  final String sku;
  final String description;
  final double qty;
  final double rate;
  final double taxRate;

  InvoiceItem({
    required this.name,
    this.sku = '',
    required this.description,
    required this.qty,
    required this.rate,
    this.taxRate = 0.0,
  });

  double get amount => qty * rate;

  Map<String, dynamic> toJson() => {
        'name': name,
        'sku': sku,
        'description': description,
        'qty': qty,
        'rate': rate,
        'taxRate': taxRate,
      };

  factory InvoiceItem.fromJson(Map<String, dynamic> json) => InvoiceItem(
        name: json['name'] ?? '',
        sku: json['sku'] ?? '',
        description: json['description'] ?? '',
        qty: (json['qty'] as num).toDouble(),
        rate: (json['rate'] as num).toDouble(),
        taxRate: (json['taxRate'] as num?)?.toDouble() ?? 0.0,
      );
}

class Invoice {
  final String id;
  final String companyId;
  final String customerName;
  final double amount; // Total amount after tax
  final String date;
  final String description;

  // New fields for PDF generation
  final String? dueDate;
  final String? terms;
  final String? billToAddress;
  final String? shipToAddress;
  final double taxRate;
  final List<InvoiceItem> items;

  // New static snapshot fields for historical accuracy
  final String companyNameSnapshot;
  final String? companyAddressSnapshot;
  final String? companyPhoneSnapshot;
  final String? companyLogoPathSnapshot;
  final String companyCurrencySnapshot;
  final String companyCurrencySymbolSnapshot;
  final String? companyCustomTermsSnapshot;
  final String? companyTaxIdSnapshot;

  final String? customerEmailSnapshot;
  final String? customerPhoneSnapshot;

  Invoice({
    required this.id,
    required this.companyId,
    required this.customerName,
    required this.amount,
    required this.date,
    required this.description,
    required this.companyNameSnapshot,
    required this.companyCurrencySnapshot,
    required this.companyCurrencySymbolSnapshot,
    this.companyAddressSnapshot,
    this.companyPhoneSnapshot,
    this.companyLogoPathSnapshot,
    this.companyCustomTermsSnapshot,
    this.companyTaxIdSnapshot,
    this.customerEmailSnapshot,
    this.customerPhoneSnapshot,
    this.dueDate,
    this.terms,
    this.billToAddress,
    this.shipToAddress,
    this.taxRate = 0.0,
    this.items = const [],
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'companyId': companyId,
      'customerName': customerName,
      'amount': amount,
      'date': date,
      'description': description,
      'companyNameSnapshot': companyNameSnapshot,
      'companyCurrencySnapshot': companyCurrencySnapshot,
      'companyCurrencySymbolSnapshot': companyCurrencySymbolSnapshot,
      'companyAddressSnapshot': companyAddressSnapshot,
      'companyPhoneSnapshot': companyPhoneSnapshot,
      'companyLogoPathSnapshot': companyLogoPathSnapshot,
      'companyCustomTermsSnapshot': companyCustomTermsSnapshot,
      'companyTaxIdSnapshot': companyTaxIdSnapshot,
      'customerEmailSnapshot': customerEmailSnapshot,
      'customerPhoneSnapshot': customerPhoneSnapshot,
      'dueDate': dueDate,
      'terms': terms,
      'billToAddress': billToAddress,
      'shipToAddress': shipToAddress,
      'taxRate': taxRate,
      'items': items.map((i) => i.toJson()).toList(),
    };
  }

  factory Invoice.fromJson(Map<String, dynamic> json) {
    return Invoice(
      id: json['id'],
      companyId: json['companyId'],
      customerName: json['customerName'],
      amount: (json['amount'] as num).toDouble(),
      date: json['date'],
      description: json['description'],
      companyNameSnapshot: json['companyNameSnapshot'] ?? 'Unknown Company',
      companyCurrencySnapshot: json['companyCurrencySnapshot'] ?? 'USD',
      companyCurrencySymbolSnapshot: json['companyCurrencySymbolSnapshot'] ?? '\$',
      companyAddressSnapshot: json['companyAddressSnapshot'],
      companyPhoneSnapshot: json['companyPhoneSnapshot'],
      companyLogoPathSnapshot: json['companyLogoPathSnapshot'],
      companyCustomTermsSnapshot: json['companyCustomTermsSnapshot'],
      companyTaxIdSnapshot: json['companyTaxIdSnapshot'],
      customerEmailSnapshot: json['customerEmailSnapshot'],
      customerPhoneSnapshot: json['customerPhoneSnapshot'],
      dueDate: json['dueDate'],
      terms: json['terms'],
      billToAddress: json['billToAddress'],
      shipToAddress: json['shipToAddress'],
      taxRate: json['taxRate'] != null ? (json['taxRate'] as num).toDouble() : 0.0,
      items: json['items'] != null
          ? (json['items'] as List).map((i) => InvoiceItem.fromJson(i)).toList()
          : [],
    );
  }
}
