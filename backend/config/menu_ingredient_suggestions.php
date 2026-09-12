<?php

return [
    // Applied before matching so common misspellings resolve to one canonical term.
    'replacements' => [
        'ผัดกระเพราะ' => 'กะเพรา',
        'ผัดกะเพราะ' => 'กะเพรา',
        'ผัดกระเพรา' => 'กะเพรา',
        'กระเพราะ' => 'กะเพรา',
        'กะเพราะ' => 'กะเพรา',
        'กระเพรา' => 'กะเพรา',
        'คั่วกลิ่ง' => 'คั่วกลิ้ง',
        'คั่วกริ้ง' => 'คั่วกลิ้ง',
    ],

    // These words may describe branding or presentation, but never imply ingredients.
    'marketing_terms' => [
        'ภูเขาไฟระเบิด',
        'ซิกเนเจอร์',
        'สูตรโบราณ',
        'สูตรดั้งเดิม',
        'สูตรคุณยาย',
        'สูตรยาย',
        'สูตรคุณแม่',
        'สูตรแม่',
        'ภูเขาไฟ',
        'ระเบิด',
        'จานเด็ด',
        'พิเศษ',
    ],

    // Semantic signals only rank clarification choices. They never create a
    // recipe or allergen conclusion without explicit vendor confirmation.
    'semantic_concepts' => [
        'spicy' => [
            'label' => 'รสเผ็ด/ร้อนแรง',
            'terms' => ['ภูเขาไฟ', 'ระเบิด', 'ไฟลุก', 'เดือด', 'แซ่บ', 'เผ็ด', 'พ่นไฟ'],
        ],
        'crispy' => [
            'label' => 'กรอบ',
            'terms' => ['กรอบ', 'กร๊อบ', 'คริสปี้'],
        ],
        'smoky' => [
            'label' => 'ย่าง/รมควัน',
            'terms' => ['ควัน', 'รมควัน', 'เตาถ่าน', 'บาร์บีคิว'],
        ],
        'traditional' => [
            'label' => 'สูตรดั้งเดิม',
            'terms' => ['สูตรยาย', 'สูตรคุณยาย', 'สูตรแม่', 'สูตรคุณแม่', 'โบราณ', 'ดั้งเดิม'],
        ],
    ],

    'base_rules' => [
        [
            'terms' => ['ข้าว'],
            'ingredient' => 'Rice',
            'quantity' => 150,
            'unit' => 'g',
            'label' => 'ข้าว',
        ],
    ],

    // Keep specific terms before broad terms such as "หมู" and "ไก่".
    'protein_rules' => [
        ['terms' => ['หมูสับ', 'หมูบด'], 'ingredient' => 'Minced Pork', 'quantity' => 90, 'unit' => 'g', 'label' => 'หมูสับ', 'family' => 'หมู'],
        ['terms' => ['หมูกรอบ'], 'ingredient' => 'Crispy Pork', 'quantity' => 90, 'unit' => 'g', 'label' => 'หมูกรอบ', 'family' => 'หมู'],
        ['terms' => ['หมูสามชั้น', 'สามชั้น'], 'ingredient' => 'Pork Belly', 'quantity' => 90, 'unit' => 'g', 'label' => 'หมูสามชั้น', 'family' => 'หมู'],
        ['terms' => ['หมู'], 'ingredient' => 'Sliced Pork', 'quantity' => 90, 'unit' => 'g', 'label' => 'หมู', 'family' => 'หมู'],
        ['terms' => ['อกไก่'], 'ingredient' => 'Chicken Breast', 'quantity' => 100, 'unit' => 'g', 'label' => 'อกไก่', 'family' => 'ไก่'],
        ['terms' => ['ไก่'], 'ingredient' => 'Chicken Thigh', 'quantity' => 100, 'unit' => 'g', 'label' => 'ไก่', 'family' => 'ไก่'],
        ['terms' => ['เนื้อวัว', 'เนื้อ'], 'ingredient' => 'Beef', 'quantity' => 90, 'unit' => 'g', 'label' => 'เนื้อ', 'family' => 'เนื้อ'],
        ['terms' => ['กุ้ง'], 'ingredient' => 'Shrimp', 'quantity' => 80, 'unit' => 'g', 'label' => 'กุ้ง', 'family' => 'กุ้ง'],
        ['terms' => ['ปลาหมึก', 'หมึก'], 'ingredient' => 'Squid', 'quantity' => 90, 'unit' => 'g', 'label' => 'ปลาหมึก', 'family' => 'ปลาหมึก'],
    ],

    'profiles' => [
        'kaprao' => [
            'label' => 'กะเพรา',
            'menu_group' => 'made_to_order',
            'aliases' => ['กะเพรา'],
            'name_pattern' => '{base}กะเพรา{protein}',
            'semantic_tags' => ['spicy'],
            'components' => [
                ['ingredient' => 'Basil', 'quantity' => 10, 'unit' => 'g'],
                ['ingredient' => 'Garlic', 'quantity' => 6, 'unit' => 'g'],
                ['ingredient' => 'Chili', 'quantity' => 4, 'unit' => 'g'],
                ['ingredient' => 'Cooking Oil', 'quantity' => 8, 'unit' => 'ml'],
                ['ingredient' => 'Oyster Sauce', 'quantity' => 10, 'unit' => 'ml'],
                ['ingredient' => 'Soy Sauce', 'quantity' => 5, 'unit' => 'ml'],
                ['ingredient' => 'Fish Sauce', 'quantity' => 5, 'unit' => 'ml'],
                ['ingredient' => 'Sugar', 'quantity' => 3, 'unit' => 'g'],
            ],
        ],
        'kua_kling' => [
            'label' => 'คั่วกลิ้ง',
            'menu_group' => 'made_to_order',
            'aliases' => ['คั่วกลิ้ง'],
            'name_pattern' => '{base}คั่วกลิ้ง{protein}',
            'prefer_minced_pork' => true,
            'semantic_tags' => ['spicy', 'traditional'],
            'components' => [
                ['ingredient' => 'Red Curry Paste', 'quantity' => 15, 'unit' => 'g'],
                ['ingredient' => 'Kaffir Lime Leaf', 'quantity' => 2, 'unit' => 'g'],
                ['ingredient' => 'Fish Sauce', 'quantity' => 5, 'unit' => 'ml'],
                ['ingredient' => 'Sugar', 'quantity' => 2, 'unit' => 'g'],
                ['ingredient' => 'Cooking Oil', 'quantity' => 3, 'unit' => 'ml'],
            ],
        ],
        'garlic_pepper' => [
            'label' => 'กระเทียมพริกไทย',
            'menu_group' => 'made_to_order',
            'aliases' => ['กระเทียมพริกไทย', 'หมูกระเทียม', 'ไก่กระเทียม'],
            'name_pattern' => '{base}{protein}กระเทียมพริกไทย',
            'semantic_tags' => ['traditional'],
            'components' => [
                ['ingredient' => 'Garlic', 'quantity' => 10, 'unit' => 'g'],
                ['ingredient' => 'Pepper', 'quantity' => 2, 'unit' => 'g'],
                ['ingredient' => 'Cooking Oil', 'quantity' => 8, 'unit' => 'ml'],
                ['ingredient' => 'Oyster Sauce', 'quantity' => 8, 'unit' => 'ml'],
                ['ingredient' => 'Soy Sauce', 'quantity' => 5, 'unit' => 'ml'],
                ['ingredient' => 'Sugar', 'quantity' => 2, 'unit' => 'g'],
            ],
        ],
        'stir_fried_chili' => [
            'label' => 'ผัดพริก',
            'menu_group' => 'made_to_order',
            'aliases' => ['ผัดพริก'],
            'name_pattern' => '{base}{protein}ผัดพริก',
            'semantic_tags' => ['spicy'],
            'components' => [
                ['ingredient' => 'Chili', 'quantity' => 10, 'unit' => 'g'],
                ['ingredient' => 'Garlic', 'quantity' => 6, 'unit' => 'g'],
                ['ingredient' => 'Onion', 'quantity' => 30, 'unit' => 'g'],
                ['ingredient' => 'Cooking Oil', 'quantity' => 8, 'unit' => 'ml'],
                ['ingredient' => 'Oyster Sauce', 'quantity' => 10, 'unit' => 'ml'],
                ['ingredient' => 'Soy Sauce', 'quantity' => 5, 'unit' => 'ml'],
                ['ingredient' => 'Fish Sauce', 'quantity' => 3, 'unit' => 'ml'],
                ['ingredient' => 'Sugar', 'quantity' => 3, 'unit' => 'g'],
            ],
        ],
        'fried' => [
            'label' => 'ทอด',
            'menu_group' => 'made_to_order',
            'aliases' => ['หมูทอด', 'ไก่ทอด', 'เนื้อทอด'],
            'name_pattern' => '{base}{protein}ทอด',
            'semantic_tags' => ['crispy'],
            'components' => [
                ['ingredient' => 'Garlic', 'quantity' => 4, 'unit' => 'g'],
                ['ingredient' => 'Pepper', 'quantity' => 2, 'unit' => 'g'],
                ['ingredient' => 'Fish Sauce', 'quantity' => 5, 'unit' => 'ml'],
                ['ingredient' => 'Soy Sauce', 'quantity' => 3, 'unit' => 'ml'],
                ['ingredient' => 'Cooking Oil', 'quantity' => 15, 'unit' => 'ml'],
            ],
        ],
        'grilled' => [
            'label' => 'ย่าง',
            'menu_group' => 'made_to_order',
            'aliases' => ['หมูย่าง', 'ไก่ย่าง', 'เนื้อย่าง'],
            'name_pattern' => '{base}{protein}ย่าง',
            'semantic_tags' => ['smoky'],
            'components' => [
                ['ingredient' => 'Garlic', 'quantity' => 4, 'unit' => 'g'],
                ['ingredient' => 'Pepper', 'quantity' => 2, 'unit' => 'g'],
                ['ingredient' => 'Oyster Sauce', 'quantity' => 5, 'unit' => 'ml'],
                ['ingredient' => 'Soy Sauce', 'quantity' => 5, 'unit' => 'ml'],
                ['ingredient' => 'Sugar', 'quantity' => 3, 'unit' => 'g'],
            ],
        ],
    ],
];
