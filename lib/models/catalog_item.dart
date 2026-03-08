class CatalogItem {
  final String id;
  final String companyId; // The tenant this item belongs to
  final String name;
  final String description;
  final String sku;
  final double unitPrice; // Represents base price, in future consider int (cents)
  final double defaultTaxRate; // Percentage (e.g., 5.0 for 5%)
  final bool isInventoryTracked;

  CatalogItem({
    required this.id,
    required this.companyId,
    required this.name,
    this.description = '',
    this.sku = '',
    required this.unitPrice,
    this.defaultTaxRate = 0.0,
    this.isInventoryTracked = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'companyId': companyId,
      'name': name,
      'description': description,
      'sku': sku,
      'unitPrice': unitPrice,
      'defaultTaxRate': defaultTaxRate,
      'isInventoryTracked': isInventoryTracked,
    };
  }

  factory CatalogItem.fromJson(Map<String, dynamic> json) {
    return CatalogItem(
      id: json['id'] ?? '',
      companyId: json['companyId'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      sku: json['sku'] ?? '',
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0.0,
      defaultTaxRate: (json['defaultTaxRate'] as num?)?.toDouble() ?? 0.0,
      isInventoryTracked: json['isInventoryTracked'] ?? false,
    );
  }
}
