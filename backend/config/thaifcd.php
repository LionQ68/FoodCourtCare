<?php

return [
    'base_url' => env('THAIFCD_BASE_URL', 'https://inmu.mahidol.ac.th/thaifcd'),
    'anamai_base_url' => env('THAIFCD_ANAMAI_BASE_URL', 'https://thaifcd.anamai.moph.go.th/nss'),
    'database_code' => 'STD',

    /*
     * Keep automatic matching deliberately strict. A close textual match is not
     * enough when the species or preparation state differs.
     */
    'minimum_match_score' => 0.84,
    'minimum_margin' => 0.08,
    'preferred_preparation' => 'raw',

    'preparation_terms' => [
        'raw', 'fresh', 'boiled', 'fried', 'deep-fried', 'roasted', 'grilled',
        'steamed', 'dried', 'sun-dried', 'pickled', 'canned', 'cooked',
        'fermented', 'smoked', 'salted', 'seasoned', 'braised', 'baked',
    ],

    'search_stop_words' => [
        'and', 'or', 'the', 'with', 'without', 'in', 'of', 'for', 'style',
        'fresh', 'raw', 'dried', 'cooked', 'steamed', 'fried', 'roasted',
    ],

    /*
     * Curated decisions are explicit, reviewable exceptions to automatic
     * matching. Catfish is confirmed by the product owner in this import.
     */
    'overrides' => [
        'catfish' => [
            'food_id' => '1094',
            'expected_name' => 'Batrachian walking catfish, raw',
            'reason' => 'Explicitly confirmed by the product owner; use the raw ingredient reference.',
        ],
    ],

    /*
     * The 26 nutrients selected for FoodCourtCare. Values are stored per 100 g.
     * source_tags allows the importer to tolerate known ThaiFCD tag variants.
     */
    'nutrients' => [
        ['code' => 'energy', 'name' => 'Energy', 'name_th' => 'พลังงาน', 'unit' => 'kcal', 'source_tags' => ['ENERC']],
        ['code' => 'protein', 'name' => 'Protein', 'name_th' => 'โปรตีน', 'unit' => 'g', 'source_tags' => ['PROTCNT']],
        ['code' => 'carbohydrate', 'name' => 'Available carbohydrate', 'name_th' => 'คาร์โบไฮเดรต', 'unit' => 'g', 'source_tags' => ['CHOAVLDF', 'CHOAVL']],
        ['code' => 'fat', 'name' => 'Total fat', 'name_th' => 'ไขมัน', 'unit' => 'g', 'source_tags' => ['FAT']],
        ['code' => 'sugar', 'name' => 'Total sugars', 'name_th' => 'น้ำตาล', 'unit' => 'g', 'source_tags' => ['SUGAR']],
        ['code' => 'sodium', 'name' => 'Sodium', 'name_th' => 'โซเดียม', 'unit' => 'mg', 'source_tags' => ['NA']],
        ['code' => 'calcium', 'name' => 'Calcium', 'name_th' => 'แคลเซียม', 'unit' => 'mg', 'source_tags' => ['CA']],
        ['code' => 'phosphorus', 'name' => 'Phosphorus', 'name_th' => 'ฟอสฟอรัส', 'unit' => 'mg', 'source_tags' => ['P']],
        ['code' => 'magnesium', 'name' => 'Magnesium', 'name_th' => 'แมกนีเซียม', 'unit' => 'mg', 'source_tags' => ['MG']],
        ['code' => 'potassium', 'name' => 'Potassium', 'name_th' => 'โพแทสเซียม', 'unit' => 'mg', 'source_tags' => ['K']],
        ['code' => 'iron', 'name' => 'Iron', 'name_th' => 'เหล็ก', 'unit' => 'mg', 'source_tags' => ['FE']],
        ['code' => 'zinc', 'name' => 'Zinc', 'name_th' => 'สังกะสี', 'unit' => 'mg', 'source_tags' => ['ZN']],
        ['code' => 'copper', 'name' => 'Copper', 'name_th' => 'ทองแดง', 'unit' => 'mg', 'source_tags' => ['CU']],
        ['code' => 'selenium', 'name' => 'Selenium', 'name_th' => 'ซีลีเนียม', 'unit' => 'µg', 'source_tags' => ['SE']],
        ['code' => 'vitamin_a', 'name' => 'Vitamin A (RAE)', 'name_th' => 'วิตามินเอ', 'unit' => 'µg RAE', 'source_tags' => ['VITA_RAE']],
        ['code' => 'vitamin_d', 'name' => 'Vitamin D', 'name_th' => 'วิตามินดี', 'unit' => 'µg', 'source_tags' => ['VITD']],
        ['code' => 'vitamin_b1', 'name' => 'Thiamin', 'name_th' => 'วิตามินบี 1', 'unit' => 'mg', 'source_tags' => ['THIA']],
        ['code' => 'vitamin_b2', 'name' => 'Riboflavin', 'name_th' => 'วิตามินบี 2', 'unit' => 'mg', 'source_tags' => ['RIBF']],
        ['code' => 'niacin', 'name' => 'Niacin', 'name_th' => 'ไนอะซิน', 'unit' => 'mg', 'source_tags' => ['NIA']],
        ['code' => 'vitamin_c', 'name' => 'Vitamin C', 'name_th' => 'วิตามินซี', 'unit' => 'mg', 'source_tags' => ['VITC']],
        ['code' => 'dietary_fiber', 'name' => 'Dietary fibre', 'name_th' => 'ใยอาหาร', 'unit' => 'g', 'source_tags' => ['FIBTG']],
        ['code' => 'saturated_fat', 'name' => 'Saturated fat', 'name_th' => 'ไขมันอิ่มตัว', 'unit' => 'g', 'source_tags' => ['FASAT']],
        ['code' => 'trans_fat', 'name' => 'Trans fat', 'name_th' => 'ไขมันทรานส์', 'unit' => 'g', 'source_tags' => ['FATRN', 'FATRS']],
        ['code' => 'cholesterol', 'name' => 'Cholesterol', 'name_th' => 'คอเลสเตอรอล', 'unit' => 'mg', 'source_tags' => ['CHOLE']],
        ['code' => 'folate', 'name' => 'Folate, total', 'name_th' => 'โฟเลต', 'unit' => 'µg', 'source_tags' => ['FOL']],
        ['code' => 'vitamin_b12', 'name' => 'Vitamin B-12', 'name_th' => 'วิตามินบี 12', 'unit' => 'µg', 'source_tags' => ['VITB12']],
    ],
];
