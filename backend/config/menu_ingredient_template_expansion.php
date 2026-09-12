<?php

// Reviewed starter estimates per serving. These only create a draft; the vendor
// must verify the actual ingredients, quantities and allergens before saving.
$template = static function (
    string $label,
    string $menuGroup,
    array $aliases,
    string $namePattern,
    array $semanticTags,
    array $components
): array {
    return [
        'label' => $label,
        'menu_group' => $menuGroup,
        'aliases' => $aliases,
        'name_pattern' => $namePattern,
        'semantic_tags' => $semanticTags,
        'components' => array_map(static fn (array $row): array => [
            'ingredient' => $row[0],
            'quantity' => $row[1],
            'unit' => $row[2],
        ], $components),
    ];
};

return [
    // อาหารตามสั่ง 10 แม่แบบ
    'fried_rice' => $template('ข้าวผัด', 'made_to_order', ['ข้าวผัด'], 'ข้าวผัด{protein}', ['traditional'], [
        ['Egg', 1, 'egg'], ['Garlic', 5, 'g'], ['Onion', 20, 'g'],
        ['Spring Onion', 5, 'g'], ['Cooking Oil', 10, 'ml'], ['Soy Sauce', 6, 'ml'],
        ['Fish Sauce', 3, 'ml'], ['Sugar', 2, 'g'],
    ]),
    'omelet' => $template('ไข่เจียว', 'made_to_order', ['ไข่เจียว', 'ข้าวไข่เจียว'], '{base}ไข่เจียว{protein}', ['traditional'], [
        ['Egg', 2, 'egg'], ['Fish Sauce', 4, 'ml'], ['Pepper', 0.5, 'g'],
        ['Cooking Oil', 15, 'ml'],
    ]),
    'pad_prik_gaeng' => $template('ผัดพริกแกง', 'made_to_order', ['ผัดพริกแกง', 'ข้าวผัดพริกแกง'], '{base}{protein}ผัดพริกแกง', ['spicy', 'traditional'], [
        ['Red Curry Paste', 15, 'g'], ['Yardlong Bean', 30, 'g'],
        ['Kaffir Lime Leaf', 2, 'g'], ['Cooking Oil', 8, 'ml'],
        ['Fish Sauce', 5, 'ml'], ['Palm Sugar', 3, 'g'],
    ]),
    'stir_fried_ginger' => $template('ผัดขิง', 'made_to_order', ['ผัดขิง', 'ขิงผัด'], '{base}{protein}ผัดขิง', ['traditional'], [
        ['Ginger', 25, 'g'], ['Onion', 25, 'g'], ['Sweet Pepper', 15, 'g'],
        ['Garlic', 5, 'g'], ['Cooking Oil', 8, 'ml'], ['Oyster Sauce', 8, 'ml'],
        ['Soy Sauce', 5, 'ml'], ['Sugar', 2, 'g'],
    ]),
    'sweet_and_sour' => $template('ผัดเปรี้ยวหวาน', 'made_to_order', ['ผัดเปรี้ยวหวาน', 'เปรี้ยวหวาน'], '{base}{protein}ผัดเปรี้ยวหวาน', ['traditional'], [
        ['Onion', 25, 'g'], ['Cucumber', 30, 'g'], ['Sweet Pepper', 20, 'g'],
        ['Tomato Ketchup', 15, 'g'], ['Cooking Oil', 8, 'ml'], ['Soy Sauce', 4, 'ml'],
        ['Sugar', 5, 'g'], ['Lime Juice', 5, 'ml'],
    ]),
    'stir_fried_kale' => $template('ผัดคะน้า', 'made_to_order', ['ผัดคะน้า', 'คะน้าผัด'], '{base}{protein}ผัดคะน้า', ['traditional'], [
        ['Chinese Kale', 80, 'g'], ['Garlic', 6, 'g'], ['Chili', 3, 'g'],
        ['Cooking Oil', 8, 'ml'], ['Oyster Sauce', 10, 'ml'],
        ['Soy Sauce', 5, 'ml'], ['Sugar', 2, 'g'],
    ]),
    'stir_fried_morning_glory' => $template('ผัดผักบุ้ง', 'made_to_order', ['ผัดผักบุ้ง', 'ผักบุ้งไฟแดง'], '{base}{protein}ผัดผักบุ้ง', ['spicy', 'traditional'], [
        ['Morning Glory', 100, 'g'], ['Garlic', 7, 'g'], ['Chili', 4, 'g'],
        ['Fermented Soybean Paste', 8, 'g'], ['Cooking Oil', 8, 'ml'],
        ['Oyster Sauce', 8, 'ml'], ['Soy Sauce', 4, 'ml'], ['Sugar', 2, 'g'],
    ]),
    'stir_fried_oyster_sauce' => $template('ผัดน้ำมันหอย', 'made_to_order', ['ผัดน้ำมันหอย', 'น้ำมันหอย'], '{base}{protein}ผัดน้ำมันหอย', ['traditional'], [
        ['Garlic', 6, 'g'], ['Onion', 25, 'g'], ['Spring Onion', 5, 'g'],
        ['Cooking Oil', 8, 'ml'], ['Oyster Sauce', 15, 'ml'],
        ['Soy Sauce', 4, 'ml'], ['Sugar', 2, 'g'],
    ]),
    'stir_fried_black_pepper' => $template('ผัดพริกไทยดำ', 'made_to_order', ['ผัดพริกไทยดำ', 'พริกไทยดำ'], '{base}{protein}ผัดพริกไทยดำ', ['traditional'], [
        ['Black Pepper', 2, 'g'], ['Garlic', 6, 'g'], ['Onion', 30, 'g'],
        ['Sweet Pepper', 20, 'g'], ['Cooking Oil', 8, 'ml'],
        ['Oyster Sauce', 10, 'ml'], ['Soy Sauce', 5, 'ml'], ['Sugar', 2, 'g'],
    ]),
    'pad_see_ew' => $template('ผัดซีอิ๊ว', 'made_to_order', ['ผัดซีอิ๊ว', 'เส้นใหญ่ผัดซีอิ๊ว'], 'ผัดซีอิ๊ว{protein}', ['traditional'], [
        ['Wide Rice Noodles', 180, 'g'], ['Egg', 1, 'egg'],
        ['Chinese Kale', 50, 'g'], ['Garlic', 5, 'g'], ['Cooking Oil', 10, 'ml'],
        ['Soy Sauce', 8, 'ml'], ['Dark Soy Sauce', 3, 'ml'],
        ['Oyster Sauce', 8, 'ml'], ['Sugar', 3, 'g'],
    ]),

    // ข้าวราดแกง 10 แม่แบบ
    'green_curry' => $template('แกงเขียวหวาน', 'curry_rice', ['แกงเขียวหวาน', 'เขียวหวาน'], 'แกงเขียวหวาน{protein}', ['spicy', 'traditional'], [
        ['Green Curry Paste', 20, 'g'], ['Coconut Milk', 120, 'ml'],
        ['Thai Eggplant', 50, 'g'], ['Sweet Pepper', 10, 'g'],
        ['Fish Sauce', 7, 'ml'], ['Palm Sugar', 4, 'g'],
    ]),
    'red_curry' => $template('แกงเผ็ด', 'curry_rice', ['แกงเผ็ด', 'แกงแดง'], 'แกงเผ็ด{protein}', ['spicy', 'traditional'], [
        ['Red Curry Paste', 20, 'g'], ['Coconut Milk', 120, 'ml'],
        ['Thai Eggplant', 45, 'g'], ['Kaffir Lime Leaf', 2, 'g'],
        ['Fish Sauce', 7, 'ml'], ['Palm Sugar', 4, 'g'],
    ]),
    'panang_curry' => $template('พะแนง', 'curry_rice', ['พะแนง', 'แกงพะแนง'], 'พะแนง{protein}', ['spicy', 'traditional'], [
        ['Panang Curry Paste', 20, 'g'], ['Coconut Milk', 100, 'ml'],
        ['Kaffir Lime Leaf', 2, 'g'], ['Sweet Pepper', 10, 'g'],
        ['Fish Sauce', 6, 'ml'], ['Palm Sugar', 4, 'g'],
    ]),
    'massaman_curry' => $template('มัสมั่น', 'curry_rice', ['มัสมั่น', 'แกงมัสมั่น'], 'มัสมั่น{protein}', ['traditional'], [
        ['Massaman Curry Paste', 20, 'g'], ['Coconut Milk', 130, 'ml'],
        ['Potato', 60, 'g'], ['Onion', 30, 'g'], ['Peanuts', 10, 'g'],
        ['Tamarind Paste', 6, 'g'], ['Fish Sauce', 6, 'ml'], ['Palm Sugar', 6, 'g'],
    ]),
    'sour_curry' => $template('แกงส้ม', 'curry_rice', ['แกงส้ม'], 'แกงส้ม{protein}', ['spicy', 'traditional'], [
        ['Sour Curry Paste', 22, 'g'], ['Chinese Cabbage', 80, 'g'],
        ['Tamarind Paste', 10, 'g'], ['Fish Sauce', 7, 'ml'], ['Palm Sugar', 4, 'g'],
    ]),
    'gaeng_kua' => $template('แกงคั่ว', 'curry_rice', ['แกงคั่ว'], 'แกงคั่ว{protein}', ['spicy', 'traditional'], [
        ['Red Curry Paste', 20, 'g'], ['Coconut Milk', 120, 'ml'],
        ['Kaffir Lime Leaf', 2, 'g'], ['Tamarind Paste', 5, 'g'],
        ['Fish Sauce', 7, 'ml'], ['Palm Sugar', 5, 'g'],
    ]),
    'jungle_curry' => $template('แกงป่า', 'curry_rice', ['แกงป่า'], 'แกงป่า{protein}', ['spicy', 'traditional'], [
        ['Red Curry Paste', 20, 'g'], ['Thai Eggplant', 50, 'g'],
        ['Yardlong Bean', 30, 'g'], ['Kaffir Lime Leaf', 2, 'g'],
        ['Chili', 4, 'g'], ['Fish Sauce', 7, 'ml'],
    ]),
    'tom_kha' => $template('ต้มข่า', 'curry_rice', ['ต้มข่า', 'ต้มข่าไก่'], 'ต้มข่า{protein}', ['traditional'], [
        ['Coconut Milk', 130, 'ml'], ['Galangal', 12, 'g'],
        ['Lemongrass', 10, 'g'], ['Kaffir Lime Leaf', 2, 'g'],
        ['Straw Mushroom', 40, 'g'], ['Fish Sauce', 7, 'ml'], ['Lime Juice', 8, 'ml'],
    ]),
    'hung_lay_curry' => $template('แกงฮังเล', 'curry_rice', ['แกงฮังเล', 'ฮังเล'], 'แกงฮังเล{protein}', ['traditional'], [
        ['Hung Lay Curry Paste', 22, 'g'], ['Ginger', 15, 'g'],
        ['Pickled Garlic', 15, 'g'], ['Tamarind Paste', 8, 'g'],
        ['Fish Sauce', 5, 'ml'], ['Palm Sugar', 5, 'g'],
    ]),
    'pad_phet' => $template('ผัดเผ็ด', 'curry_rice', ['ผัดเผ็ด'], '{base}{protein}ผัดเผ็ด', ['spicy', 'traditional'], [
        ['Red Curry Paste', 18, 'g'], ['Yardlong Bean', 30, 'g'],
        ['Kaffir Lime Leaf', 2, 'g'], ['Sweet Pepper', 12, 'g'],
        ['Cooking Oil', 8, 'ml'], ['Fish Sauce', 5, 'ml'], ['Palm Sugar', 3, 'g'],
    ]),
];
