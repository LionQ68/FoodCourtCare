<?php

return [
    /*
     * Official FoodData Central downloads are used instead of DEMO_KEY so a
     * full dry run is reproducible and is not limited by API quotas.
     */
    'datasets' => [
        [
            'name' => 'Foundation',
            'release' => '2026-04',
            'array_key' => 'FoundationFoods',
            'json_path' => 'usda/datasets/foundation_2026-04/FoodData_Central_foundation_food_json_2026-04-30.json',
            'archive_url' => 'https://fdc.nal.usda.gov/fdc-datasets/FoodData_Central_foundation_food_json_2026-04-30.zip',
        ],
        [
            'name' => 'SR Legacy',
            'release' => '2018-04',
            'array_key' => 'SRLegacyFoods',
            'json_path' => 'usda/datasets/sr_legacy_2018-04/FoodData_Central_sr_legacy_food_json_2018-04.json',
            'archive_url' => 'https://fdc.nal.usda.gov/fdc-datasets/FoodData_Central_sr_legacy_food_json_2018-04.zip',
        ],
        [
            'name' => 'Survey (FNDDS)',
            'release' => '2024-10',
            'array_key' => 'SurveyFoods',
            'json_path' => 'usda/datasets/fndds_2021-2023/surveyDownload.json',
            'archive_url' => 'https://fdc.nal.usda.gov/fdc-datasets/FoodData_Central_survey_food_json_2024-10-31.zip',
        ],
    ],

    'catalog_cache_path' => 'usda/cache/catalog.json',
    'minimum_match_score' => 0.82,
    'minimum_margin' => 0.05,

    /*
     * These words describe form/category rather than a different food. Any
     * other extra identity word makes a candidate ineligible for automatic
     * replacement (for example sugar -> sugar-apple or salt -> salt pork).
     */
    'allowed_extra_tokens' => [
        'spice', 'herb', 'vegetable', 'fruit', 'nut', 'mollusk', 'crustacean',
        'beverage', 'root', 'leaf', 'leave', 'top', 'bulb', 'shoot', 'juice',
        'table', 'iodized', 'granulated', 'plain', 'regular', 'commercial',
        'prepared', 'recipe', 'ready', 'serve', 'liquid', 'expressed', 'from',
        'grated', 'water', 'mixed', 'specie', 'whole', 'long', 'grain',
        'unenriched', 'skinless', 'boneless', 'only', 'broiler', 'fryer',
        'without', 'added', 'salt', 'salted', 'unsalted', 'milkfat', 'includes',
        'unprepared', 'uncooked', 'original',
    ],

    /* USDA nutrient IDs are stable FoodData Central identifiers. */
    'nutrient_ids' => [
        'energy' => [1008],
        'protein' => [1003],
        'carbohydrate' => [1005],
        'fat' => [1004],
        'sugar' => [2000, 1063],
        'sodium' => [1093],
        'calcium' => [1087],
        'phosphorus' => [1091],
        'magnesium' => [1090],
        'potassium' => [1092],
        'iron' => [1089],
        'zinc' => [1095],
        'copper' => [1098],
        'selenium' => [1103],
        'vitamin_a' => [1106],
        'vitamin_d' => [1114],
        'vitamin_b1' => [1165],
        'vitamin_b2' => [1166],
        'niacin' => [1167],
        'vitamin_c' => [1162],
        'dietary_fiber' => [1079],
        'saturated_fat' => [1258],
        'trans_fat' => [1257],
        'cholesterol' => [1253],
        'folate' => [1177],
        'vitamin_b12' => [1178],
    ],

    /*
     * Reviewed exceptions for short or generic names whose best official
     * records cannot be selected safely by score alone. Each entry must keep
     * the expected USDA description so a future dataset change fails closed.
     */
    'overrides' => [
        'chicken breast' => ['fdc_id' => '2646170', 'expected_name' => 'Chicken, breast, boneless, skinless, raw', 'name_th' => 'อกไก่ลอกหนัง ไม่มีกระดูก ดิบ', 'reason' => 'Exact raw boneless skinless chicken breast.'],
        'rice' => ['fdc_id' => '2708408', 'expected_name' => 'Rice, white, cooked, no added fat', 'name_th' => 'ข้าวขาวหุงสุก ไม่เติมไขมัน', 'reason' => 'The existing Thai name identifies cooked white rice.'],
        'egg' => ['fdc_id' => '2707152', 'expected_name' => 'Egg, whole, raw', 'name_th' => 'ไข่ไก่ทั้งฟอง ดิบ', 'reason' => 'Exact whole raw egg.'],
        'sugar' => ['fdc_id' => '746784', 'expected_name' => 'Sugars, granulated', 'name_th' => 'น้ำตาลทราย', 'reason' => 'Exact granulated sugar.'],
        'salt' => ['fdc_id' => '746775', 'expected_name' => 'Salt, table, iodized', 'name_th' => 'เกลือบริโภคเสริมไอโอดีน', 'reason' => 'Reviewed iodized table salt reference.'],
        'pepper' => ['fdc_id' => '170931', 'expected_name' => 'Spices, pepper, black', 'name_th' => 'พริกไทยดำ', 'reason' => 'The existing Thai name identifies black pepper.'],
        'chili' => ['fdc_id' => '170106', 'expected_name' => 'Peppers, hot chili, red, raw', 'name_th' => 'พริกขี้หนูแดงสด', 'reason' => 'Closest raw hot red chili reference; excludes prepared chili dishes.'],
        'spring onion' => ['fdc_id' => '170005', 'expected_name' => 'Onions, spring or scallions (includes tops and bulb), raw', 'name_th' => 'ต้นหอมสด รวมใบและหัว', 'reason' => 'Exact raw spring onion/scallion.'],
        'squid' => ['fdc_id' => '174223', 'expected_name' => 'Mollusks, squid, mixed species, raw', 'name_th' => 'ปลาหมึกรวมชนิด ดิบ', 'reason' => 'Exact generic raw squid.'],
        'chinese kale' => ['fdc_id' => '169404', 'expected_name' => 'Broccoli, chinese, raw', 'name_th' => 'คะน้าจีนดิบ', 'reason' => 'Chinese broccoli is the USDA name for gai lan/Chinese kale.'],
        'glass noodles' => ['fdc_id' => '174258', 'expected_name' => 'Noodles, chinese, cellophane or long rice (mung beans), dehydrated', 'name_th' => 'วุ้นเส้นถั่วเขียวแห้ง', 'reason' => 'Exact dehydrated mung-bean cellophane noodle.'],
        'chicken nuggets' => ['fdc_id' => '2706092', 'expected_name' => 'Chicken nuggets, NFS', 'name_th' => 'นักเก็ตไก่ ไม่ระบุชนิด', 'reason' => 'Exact generic chicken nuggets.'],
        'plum sauce' => ['fdc_id' => '172879', 'expected_name' => 'Sauce, plum, ready-to-serve', 'name_th' => 'ซอสบ๊วยพร้อมรับประทาน', 'reason' => 'Exact ready-to-serve plum sauce.'],
        'breadcrumbs' => ['fdc_id' => '174928', 'expected_name' => 'Bread, crumbs, dry, grated, plain', 'name_th' => 'เกล็ดขนมปังแห้งชนิดจืด', 'reason' => 'Exact plain dry breadcrumbs.'],
        'tomato ketchup' => ['fdc_id' => '2709733', 'expected_name' => 'Ketchup', 'name_th' => 'ซอสมะเขือเทศ', 'reason' => 'Exact generic ketchup.'],
        'condensed milk' => ['fdc_id' => '2705402', 'expected_name' => 'Milk, condensed, sweetened', 'name_th' => 'นมข้นหวาน', 'reason' => 'Exact sweetened condensed milk.'],
        'watermelon' => ['fdc_id' => '167765', 'expected_name' => 'Watermelon, raw', 'name_th' => 'แตงโมสด', 'reason' => 'Exact raw watermelon.'],
        'ripe mango' => ['fdc_id' => '2709242', 'expected_name' => 'Mango, raw', 'name_th' => 'มะม่วงสุกสด', 'reason' => 'Closest generic raw edible mango reference.'],
        'salmon fillet' => ['fdc_id' => '2706284', 'expected_name' => 'Fish, salmon, raw', 'name_th' => 'ปลาแซลมอนดิบ', 'reason' => 'Closest generic raw salmon reference without inventing a species.'],
        'edamame' => ['fdc_id' => '168410', 'expected_name' => 'Edamame, frozen, unprepared', 'name_th' => 'ถั่วแระญี่ปุ่นแช่แข็ง ยังไม่ปรุง', 'reason' => 'Closest unprepared edamame reference.'],
        'japanese sesame dressing' => ['fdc_id' => '2710211', 'expected_name' => 'Sesame dressing', 'name_th' => 'น้ำสลัดงา', 'reason' => 'Closest generic sesame dressing; no brand was specified.'],
        'almond flakes' => ['fdc_id' => '2346393', 'expected_name' => 'Nuts, almonds, whole, raw', 'name_th' => 'อัลมอนด์ดิบสไลซ์', 'reason' => 'Slicing does not materially change raw almond nutrient composition.'],
        'steamed glutinous rice' => ['fdc_id' => '2708422', 'expected_name' => 'Rice, white, cooked, glutinous', 'name_th' => 'ข้าวเหนียวขาวนึ่งสุก', 'reason' => 'Exact cooked white glutinous rice.'],
        'cheese sauce' => ['fdc_id' => '2705808', 'expected_name' => 'Cheese sauce', 'name_th' => 'ซอสชีส', 'reason' => 'Exact generic cheese sauce.'],
        'brewed espresso' => ['fdc_id' => '171891', 'expected_name' => 'Beverages, coffee, brewed, espresso, restaurant-prepared', 'name_th' => 'กาแฟเอสเปรสโซชง', 'reason' => 'Exact brewed espresso.'],
        'thai spearmint' => ['fdc_id' => '173475', 'expected_name' => 'Spearmint, fresh', 'name_th' => 'สะระแหน่สด', 'reason' => 'The existing Thai name identifies fresh spearmint.'],
        'sriracha chili sauce' => ['fdc_id' => '171186', 'expected_name' => 'Sauce, hot chile, sriracha', 'name_th' => 'ซอสพริกศรีราชา', 'reason' => 'Exact generic sriracha hot chile sauce.'],
        'bbq sauce' => ['fdc_id' => '2709750', 'expected_name' => 'Barbecue sauce', 'name_th' => 'ซอสบาร์บีคิว', 'reason' => 'Exact generic barbecue sauce.'],
    ],

    'translations' => [
        '2707442' => 'ซอสถั่วเหลือง',
        '2706457' => 'น้ำปลา',
        '2705385' => 'นมโคเต็มมันเนย',
        '175179' => 'กุ้งดิบ',
        '168156' => 'น้ำมะนาวสด',
        '170931' => 'พริกไทยดำ',
        '169231' => 'รากขิงสด',
        '2515376' => 'ถั่วลิสงดิบ',
        '170499' => 'หอมแดงสด',
        '2710190' => 'น้ำมันงา',
        '2705399' => 'นมข้นจืดเต็มมันเนย',
        '170174' => 'น้ำมะพร้าวสด',
        '2710278' => 'น้ำเชื่อม',
        '2512380' => 'ข้าวกล้องเมล็ดยาว ไม่เสริมสารอาหาร ดิบ',
        '168874' => 'ควินัวยังไม่ปรุง',
        '2709223' => 'อะโวคาโดสด',
        '2709792' => 'ผักสลัดรวมสด',
        '2710186' => 'น้ำมันมะกอก',
        '2706366' => 'กุ้งแห้ง',
        '169210' => 'หน่อไม้ดิบ',
        '2707445' => 'ซอสเทอริยากิ',
    ],
];
