class IngredientNutrientDefinition {
  final String code;
  final String nameTh;
  final String name;
  final String unit;

  const IngredientNutrientDefinition({
    required this.code,
    required this.nameTh,
    required this.name,
    required this.unit,
  });
}

const ingredientNutrientDefinitions = <IngredientNutrientDefinition>[
  IngredientNutrientDefinition(
    code: 'energy',
    nameTh: 'พลังงานทั้งหมด',
    name: 'Energy',
    unit: 'kcal',
  ),
  IngredientNutrientDefinition(
    code: 'protein',
    nameTh: 'โปรตีน',
    name: 'Protein',
    unit: 'g',
  ),
  IngredientNutrientDefinition(
    code: 'carbohydrate',
    nameTh: 'คาร์โบไฮเดรต',
    name: 'Carbohydrate',
    unit: 'g',
  ),
  IngredientNutrientDefinition(
    code: 'fat',
    nameTh: 'ไขมันทั้งหมด',
    name: 'Total fat',
    unit: 'g',
  ),
  IngredientNutrientDefinition(
    code: 'sugar',
    nameTh: 'น้ำตาล',
    name: 'Sugar',
    unit: 'g',
  ),
  IngredientNutrientDefinition(
    code: 'sodium',
    nameTh: 'โซเดียม',
    name: 'Sodium',
    unit: 'mg',
  ),
  IngredientNutrientDefinition(
    code: 'calcium',
    nameTh: 'แคลเซียม',
    name: 'Calcium',
    unit: 'mg',
  ),
  IngredientNutrientDefinition(
    code: 'phosphorus',
    nameTh: 'ฟอสฟอรัส',
    name: 'Phosphorus',
    unit: 'mg',
  ),
  IngredientNutrientDefinition(
    code: 'magnesium',
    nameTh: 'แมกนีเซียม',
    name: 'Magnesium',
    unit: 'mg',
  ),
  IngredientNutrientDefinition(
    code: 'potassium',
    nameTh: 'โพแทสเซียม',
    name: 'Potassium',
    unit: 'mg',
  ),
  IngredientNutrientDefinition(
    code: 'iron',
    nameTh: 'เหล็ก',
    name: 'Iron',
    unit: 'mg',
  ),
  IngredientNutrientDefinition(
    code: 'zinc',
    nameTh: 'สังกะสี',
    name: 'Zinc',
    unit: 'mg',
  ),
  IngredientNutrientDefinition(
    code: 'copper',
    nameTh: 'ทองแดง',
    name: 'Copper',
    unit: 'mg',
  ),
  IngredientNutrientDefinition(
    code: 'selenium',
    nameTh: 'ซีลีเนียม',
    name: 'Selenium',
    unit: 'µg',
  ),
  IngredientNutrientDefinition(
    code: 'vitamin_a',
    nameTh: 'วิตามินเอ',
    name: 'Vitamin A',
    unit: 'µg RAE',
  ),
  IngredientNutrientDefinition(
    code: 'vitamin_d',
    nameTh: 'วิตามินดี',
    name: 'Vitamin D',
    unit: 'µg',
  ),
  IngredientNutrientDefinition(
    code: 'vitamin_b1',
    nameTh: 'วิตามินบี 1',
    name: 'Thiamin',
    unit: 'mg',
  ),
  IngredientNutrientDefinition(
    code: 'vitamin_b2',
    nameTh: 'วิตามินบี 2',
    name: 'Riboflavin',
    unit: 'mg',
  ),
  IngredientNutrientDefinition(
    code: 'niacin',
    nameTh: 'ไนอะซิน',
    name: 'Niacin',
    unit: 'mg',
  ),
  IngredientNutrientDefinition(
    code: 'vitamin_c',
    nameTh: 'วิตามินซี',
    name: 'Vitamin C',
    unit: 'mg',
  ),
  IngredientNutrientDefinition(
    code: 'dietary_fiber',
    nameTh: 'ใยอาหาร',
    name: 'Dietary fibre',
    unit: 'g',
  ),
  IngredientNutrientDefinition(
    code: 'saturated_fat',
    nameTh: 'ไขมันอิ่มตัว',
    name: 'Saturated fat',
    unit: 'g',
  ),
  IngredientNutrientDefinition(
    code: 'trans_fat',
    nameTh: 'ไขมันทรานส์',
    name: 'Trans fat',
    unit: 'g',
  ),
  IngredientNutrientDefinition(
    code: 'cholesterol',
    nameTh: 'คอเลสเตอรอล',
    name: 'Cholesterol',
    unit: 'mg',
  ),
  IngredientNutrientDefinition(
    code: 'folate',
    nameTh: 'โฟเลต',
    name: 'Folate',
    unit: 'µg',
  ),
  IngredientNutrientDefinition(
    code: 'vitamin_b12',
    nameTh: 'วิตามินบี 12',
    name: 'Vitamin B12',
    unit: 'µg',
  ),
];

const primaryIngredientNutrientCodes = <String>{
  'energy',
  'protein',
  'carbohydrate',
  'fat',
  'sugar',
  'sodium',
};
