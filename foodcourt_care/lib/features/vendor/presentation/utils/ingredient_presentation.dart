String ingredientDisplayName(Map<String, dynamic> ingredient) {
  final thaiName = ingredient['name_th']?.toString().trim() ?? '';
  if (thaiName.isNotEmpty) return thaiName;

  return ingredient['name']?.toString().trim() ?? '';
}

String vendorIngredientUnitLabel(String? unit) {
  switch (unit) {
    case 'g':
      return 'กรัม';
    case 'kg':
      return 'กิโลกรัม';
    case 'ml':
      return 'มิลลิลิตร';
    case 'L':
    case 'l':
      return 'ลิตร';
    case 'piece':
      return 'ชิ้น';
    case 'egg':
      return 'ฟอง';
    case 'tablespoon':
      return 'ช้อนโต๊ะ';
    case 'teaspoon':
      return 'ช้อนชา';
    case 'cup':
      return 'ถ้วย';
    case 'bowl':
      return 'ชาม';
    case 'bottle':
      return 'ขวด';
    case 'can':
      return 'กระป๋อง';
    case 'pack':
      return 'แพ็ก';
    default:
      return unit?.trim() ?? '';
  }
}
