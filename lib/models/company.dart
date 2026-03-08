class Company {
  final String id;
  final String name;
  final String ownerEmail;
  final String? logoPath;
  final String? address;
  final String? phone;
  final String currency;
  final String currencySymbol;
  final String? customTerms;
  final String? taxId;
  final String? ownerUid;

  Company({
    required this.id,
    required this.name,
    required this.ownerEmail,
    this.logoPath,
    this.address,
    this.phone,
    this.currency = 'USD',
    this.currencySymbol = '\$',
    this.customTerms,
    this.taxId,
    this.ownerUid,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'ownerEmail': ownerEmail,
      'logoPath': logoPath,
      'address': address,
      'phone': phone,
      'currency': currency,
      'currencySymbol': currencySymbol,
      'customTerms': customTerms,
      'taxId': taxId,
      'ownerUid': ownerUid,
    };
  }

  factory Company.fromJson(Map<String, dynamic> json) {
    return Company(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      ownerEmail: json['ownerEmail'] ?? '',
      logoPath: json['logoPath'],
      address: json['address'],
      phone: json['phone'],
      currency: json['currency'] ?? 'USD',
      currencySymbol: json['currencySymbol'] ?? '\$',
      customTerms: json['customTerms'],
      taxId: json['taxId'],
      ownerUid: json['ownerUid'],
    );
  }
}
