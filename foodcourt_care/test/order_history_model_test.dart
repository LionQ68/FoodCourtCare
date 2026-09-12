import 'package:flutter_test/flutter_test.dart';
import 'package:foodcourt_care/features/orders/domain/models/order_model.dart';

void main() {
  test('order history reads menu name and image from the current menu', () {
    final order = OrderModel.fromJson({
      'id': 1,
      'items': [
        {
          'id': 2,
          'quantity': 1,
          'unit_price': 40,
          'total_price': 40,
          'menu': {
            'image': 'menus/pad-kaprao.jpg',
            'food': {'name': 'ข้าวกะเพราหมูสับ'},
          },
        },
      ],
    });

    expect(order.items.single.menuName, 'ข้าวกะเพราหมูสับ');
    expect(order.items.single.imagePath, 'menus/pad-kaprao.jpg');
  });

  test('old order can fall back to its immutable receipt details', () {
    final order = OrderModel.fromJson({
      'id': 1,
      'items': [
        {'id': 2, 'quantity': 1, 'unit_price': 40, 'total_price': 40},
      ],
      'receipt_snapshot': {
        'items': [
          {'name': 'ข้าวผัดหมู', 'image': 'menus/fried-rice.jpg'},
        ],
      },
    });

    expect(order.items.single.menuName, 'ข้าวผัดหมู');
    expect(order.items.single.imagePath, 'menus/fried-rice.jpg');
  });
}
