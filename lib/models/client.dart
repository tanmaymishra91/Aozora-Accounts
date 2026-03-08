class Client {
  final String id;
  final String companyId; // The tenant this client belongs to
  final String businessName;
  final String primaryContactName;
  final String email;
  final String phone;
  final String address;
  final String paymentTerms; // e.g., 'Net 15', 'Net 30', 'Due on Receipt'

  Client({
    required this.id,
    required this.companyId,
    required this.businessName,
    required this.primaryContactName,
    required this.email,
    required this.phone,
    required this.address,
    this.paymentTerms = 'Due on Receipt',
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'companyId': companyId,
      'businessName': businessName,
      'primaryContactName': primaryContactName,
      'email': email,
      'phone': phone,
      'address': address,
      'paymentTerms': paymentTerms,
    };
  }

  factory Client.fromJson(Map<String, dynamic> json) {
    return Client(
      id: json['id'] ?? '',
      companyId: json['companyId'] ?? '',
      businessName: json['businessName'] ?? '',
      primaryContactName: json['primaryContactName'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      address: json['address'] ?? '',
      paymentTerms: json['paymentTerms'] ?? 'Due on Receipt',
    );
  }
}
