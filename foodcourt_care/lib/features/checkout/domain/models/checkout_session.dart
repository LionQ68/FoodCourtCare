class CheckoutItemOption {
  final int id;
  final String name;
  final double price;
  final double priceAdjustment;

  const CheckoutItemOption({
    required this.id,
    required this.name,
    required this.price,
    required this.priceAdjustment,
  });

  factory CheckoutItemOption.fromJson(Map<String, dynamic> json) {
    return CheckoutItemOption(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      price: double.tryParse(json['price']?.toString() ?? '') ?? 0.0,
      priceAdjustment: double.tryParse(json['price_adjustment']?.toString() ?? '') ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'price_adjustment': priceAdjustment,
    };
  }
}

class CheckoutItem {
  final int vendorMenuId;
  final Map<String, dynamic> menuSnapshot;
  final List<CheckoutItemOption> selectedOptions;
  final int quantity;
  final double unitPrice;
  final double subtotal;
  final String? notes;

  const CheckoutItem({
    required this.vendorMenuId,
    required this.menuSnapshot,
    required this.selectedOptions,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
    this.notes,
  });

  factory CheckoutItem.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['selected_options'] as List? ?? [];
    return CheckoutItem(
      vendorMenuId: json['vendor_menu_id'] as int? ?? 0,
      menuSnapshot: Map<String, dynamic>.from(json['menu_snapshot'] as Map? ?? {}),
      selectedOptions: rawOptions.map((e) => CheckoutItemOption.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
      quantity: json['quantity'] as int? ?? 0,
      unitPrice: double.tryParse(json['unit_price']?.toString() ?? '') ?? 0.0,
      subtotal: double.tryParse(json['subtotal']?.toString() ?? '') ?? 0.0,
      notes: json['notes'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'vendor_menu_id': vendorMenuId,
      'menu_snapshot': menuSnapshot,
      'selected_options': selectedOptions.map((e) => e.toJson()).toList(),
      'quantity': quantity,
      'unit_price': unitPrice,
      'subtotal': subtotal,
      'notes': notes,
    };
  }
}

class CheckoutSession {
  final String uuid;
  final int userId;
  final double subtotal;
  final double discount;
  final double serviceCharge;
  final double vat;
  final double grandTotal;
  final String status;
  final String expiresAt;
  final List<CheckoutItem> items;

  const CheckoutSession({
    required this.uuid,
    required this.userId,
    required this.subtotal,
    required this.discount,
    required this.serviceCharge,
    required this.vat,
    required this.grandTotal,
    required this.status,
    required this.expiresAt,
    this.items = const [],
  });

  factory CheckoutSession.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List? ?? [];
    return CheckoutSession(
      uuid: json['uuid'] as String? ?? '',
      userId: json['user_id'] as int? ?? 0,
      subtotal: double.tryParse(json['subtotal']?.toString() ?? '') ?? 0.0,
      discount: double.tryParse(json['discount']?.toString() ?? '') ?? 0.0,
      serviceCharge: double.tryParse(json['service_charge']?.toString() ?? '') ?? 0.0,
      vat: double.tryParse(json['vat']?.toString() ?? '') ?? 0.0,
      grandTotal: double.tryParse(json['grand_total']?.toString() ?? '') ?? 0.0,
      status: json['status'] as String? ?? 'draft',
      expiresAt: json['expires_at'] as String? ?? '',
      items: rawItems.map((e) => CheckoutItem.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uuid': uuid,
      'user_id': userId,
      'subtotal': subtotal,
      'discount': discount,
      'service_charge': serviceCharge,
      'vat': vat,
      'grand_total': grandTotal,
      'status': status,
      'expires_at': expiresAt,
      'items': items.map((e) => e.toJson()).toList(),
    };
  }
}
