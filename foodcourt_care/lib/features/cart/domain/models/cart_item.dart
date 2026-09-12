import '../../../menu/domain/models/vendor_menu.dart';

class SelectedCartOption {
  final int id;
  final String name;
  final double priceAdjustment;

  SelectedCartOption({
    required this.id,
    required this.name,
    required this.priceAdjustment,
  });

  factory SelectedCartOption.fromJson(Map<String, dynamic> json) {
    return SelectedCartOption(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      priceAdjustment:
          double.tryParse(json['price_adjustment']?.toString() ?? '') ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'name': name, 'price_adjustment': priceAdjustment};
  }
}

class CartItem {
  final int id;
  final int vendorMenuId;
  final int quantity;
  final double unitPrice;
  final double subtotal;
  final String? note;
  final List<int> selectedOptions;
  final VendorMenu? vendorMenu;

  CartItem({
    required this.id,
    required this.vendorMenuId,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
    this.note,
    required this.selectedOptions,
    this.vendorMenu,
  });

  factory CartItem.fromJson(Map<String, dynamic> json) {
    final rawOpts = json['selected_options'] as List<dynamic>? ?? [];
    List<int> opts = [];
    if (rawOpts.isNotEmpty) {
      if (rawOpts.first is int) {
        opts = rawOpts.map((e) => e as int).toList();
      } else if (rawOpts.first is Map) {
        opts = rawOpts
            .map((e) => (e as Map)['id'] as int? ?? 0)
            .where((id) => id > 0)
            .toList();
      }
    }

    return CartItem(
      id: json['id'] as int? ?? 0,
      vendorMenuId: json['vendor_menu_id'] as int? ?? 0,
      quantity: json['quantity'] as int? ?? 1,
      unitPrice: double.tryParse(json['unit_price']?.toString() ?? '') ?? 0.0,
      subtotal: double.tryParse(json['subtotal']?.toString() ?? '') ?? 0.0,
      note: json['note'] as String?,
      selectedOptions: opts,
      vendorMenu: json['vendor_menu'] != null
          ? VendorMenu.fromJson(
              Map<String, dynamic>.from(json['vendor_menu'] as Map),
            )
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'vendor_menu_id': vendorMenuId,
      'quantity': quantity,
      'unit_price': unitPrice,
      'subtotal': subtotal,
      'note': note,
      'selected_options': selectedOptions,
      'vendor_menu': vendorMenu?.toJson(),
    };
  }
}

class CartSummaryItem {
  final int id;
  final int vendorMenuId;
  final String name;
  final String? image;
  final String? imageUrl;
  final int quantity;
  final double unitPrice;
  final double subtotal;
  final String? note;
  final List<SelectedCartOption> selectedOptions;
  final int estimatedCookTime;

  CartSummaryItem({
    required this.id,
    required this.vendorMenuId,
    required this.name,
    this.image,
    this.imageUrl,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
    this.note,
    required this.selectedOptions,
    required this.estimatedCookTime,
  });

  factory CartSummaryItem.fromJson(Map<String, dynamic> json) {
    final rawOpts = json['selected_options'] as List<dynamic>? ?? [];
    return CartSummaryItem(
      id: json['id'] as int? ?? 0,
      vendorMenuId: json['vendor_menu_id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      image: json['image'] as String?,
      imageUrl: json['image_url'] as String?,
      quantity: json['quantity'] as int? ?? 1,
      unitPrice: double.tryParse(json['unit_price']?.toString() ?? '') ?? 0.0,
      subtotal: double.tryParse(json['subtotal']?.toString() ?? '') ?? 0.0,
      note: json['note'] as String?,
      selectedOptions: rawOpts
          .map(
            (e) => SelectedCartOption.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
      estimatedCookTime: json['estimated_cook_time'] as int? ?? 0,
    );
  }
}

class VendorCartGroup {
  final int vendorId;
  final String shopName;
  final String? logo;
  final double subtotal;
  final int estimatedCookTime;
  final List<int> items;

  VendorCartGroup({
    required this.vendorId,
    required this.shopName,
    this.logo,
    required this.subtotal,
    required this.estimatedCookTime,
    required this.items,
  });

  factory VendorCartGroup.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? [];
    return VendorCartGroup(
      vendorId: json['vendor_id'] as int? ?? 0,
      shopName: json['shop_name'] as String? ?? '',
      logo: json['logo'] as String?,
      subtotal: double.tryParse(json['subtotal']?.toString() ?? '') ?? 0.0,
      estimatedCookTime: json['estimated_cook_time'] as int? ?? 0,
      items: rawItems.map((e) => e as int).toList(),
    );
  }
}

class CartSummary {
  final List<VendorCartGroup> vendors;
  final List<CartSummaryItem> items;
  final double subtotal;
  final double serviceFee;
  final double discount;
  final double grandTotal;
  final int estimatedCookTime;

  CartSummary({
    required this.vendors,
    required this.items,
    required this.subtotal,
    required this.serviceFee,
    required this.discount,
    required this.grandTotal,
    required this.estimatedCookTime,
  });

  factory CartSummary.fromJson(Map<String, dynamic> json) {
    final rawVendors = json['vendors'] as List<dynamic>? ?? [];
    final rawItems = json['items'] as List<dynamic>? ?? [];

    return CartSummary(
      vendors: rawVendors
          .map(
            (e) =>
                VendorCartGroup.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
      items: rawItems
          .map(
            (e) =>
                CartSummaryItem.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
      subtotal: double.tryParse(json['subtotal']?.toString() ?? '') ?? 0.0,
      serviceFee: double.tryParse(json['service_fee']?.toString() ?? '') ?? 0.0,
      discount: double.tryParse(json['discount']?.toString() ?? '') ?? 0.0,
      grandTotal: double.tryParse(json['grand_total']?.toString() ?? '') ?? 0.0,
      estimatedCookTime: json['estimated_cook_time'] as int? ?? 0,
    );
  }
}
