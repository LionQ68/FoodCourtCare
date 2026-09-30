<?php

return [
    /*
     * Every calculated target returned by the health dashboard carries one or
     * more of these references. Keep URLs and publication versions here so a
     * calculation can be audited without relying on UI copy.
     */
    'sources' => [
        'thai_dri_2020' => [
            'organization' => 'Bureau of Nutrition, Department of Health, Thailand',
            'title' => 'Dietary Reference Intake for Thais 2020',
            'year' => 2020,
            'url' => 'https://nutrition2.anamai.moph.go.th/th/book/194307',
        ],
        'nih_dri' => [
            'organization' => 'NIH Office of Dietary Supplements',
            'title' => 'Nutrient Recommendations and Databases — Dietary Reference Intakes',
            'year' => 2026,
            'url' => 'https://ods.od.nih.gov/HealthInformation/nutrientrecommendations/',
        ],
        'mifflin_1990' => [
            'organization' => 'American Journal of Clinical Nutrition',
            'title' => 'A new predictive equation for resting energy expenditure in healthy individuals',
            'year' => 1990,
            'url' => 'https://pubmed.ncbi.nlm.nih.gov/2305711/',
        ],
        'fao_pal_2004' => [
            'organization' => 'FAO/WHO/UNU',
            'title' => 'Human energy requirements',
            'year' => 2004,
            'url' => 'https://www.fao.org/4/y5686e/y5686e07.htm',
        ],
        'who_fat_2023' => [
            'organization' => 'World Health Organization',
            'title' => 'Saturated fatty acid and trans-fatty acid intake for adults and children',
            'year' => 2023,
            'url' => 'https://www.who.int/publications/i/item/9789240073630',
        ],
        'who_healthy_diet' => [
            'organization' => 'World Health Organization',
            'title' => 'Healthy diet',
            'year' => 2026,
            'url' => 'https://www.who.int/health-topics/healthy-diet',
        ],
        'ada_2026' => [
            'organization' => 'American Diabetes Association',
            'title' => 'Standards of Care in Diabetes—2026: Facilitating Positive Health Behaviors',
            'year' => 2026,
            'url' => 'https://diabetesjournals.org/care/article/49/Supplement_1/S89/163932',
        ],
        'kdigo_2024' => [
            'organization' => 'Kidney Disease: Improving Global Outcomes',
            'title' => 'KDIGO 2024 Clinical Practice Guideline for the Evaluation and Management of CKD',
            'year' => 2024,
            'url' => 'https://kdigo.org/guidelines/ckd-evaluation-and-management/kdigo-2024-ckd-guideline/',
        ],
    ],

    /*
     * Adult DRI fallback values. Thai DRI remains the preferred catalogue;
     * these values are explicitly attributed to the NIH DRI catalogue until
     * every Thai age/sex table has been transcribed and independently checked.
     */
    'adult_reference_values' => [
        'calcium' => ['male' => 1000, 'female' => 1000, 'unit' => 'mg'],
        'phosphorus' => ['male' => 700, 'female' => 700, 'unit' => 'mg'],
        'magnesium' => ['male' => 400, 'female' => 310, 'unit' => 'mg'],
        'potassium' => ['male' => 3400, 'female' => 2600, 'unit' => 'mg'],
        'iron' => ['male' => 8, 'female' => 18, 'unit' => 'mg'],
        'zinc' => ['male' => 11, 'female' => 8, 'unit' => 'mg'],
        'copper' => ['male' => 0.9, 'female' => 0.9, 'unit' => 'mg'],
        'selenium' => ['male' => 55, 'female' => 55, 'unit' => 'µg'],
        'vitamin_a' => ['male' => 900, 'female' => 700, 'unit' => 'µg RAE'],
        'vitamin_d' => ['male' => 15, 'female' => 15, 'unit' => 'µg'],
        'vitamin_b1' => ['male' => 1.2, 'female' => 1.1, 'unit' => 'mg'],
        'vitamin_b2' => ['male' => 1.3, 'female' => 1.1, 'unit' => 'mg'],
        'niacin' => ['male' => 16, 'female' => 14, 'unit' => 'mg'],
        'vitamin_c' => ['male' => 90, 'female' => 75, 'unit' => 'mg'],
        'folate' => ['male' => 400, 'female' => 400, 'unit' => 'µg'],
        'vitamin_b12' => ['male' => 2.4, 'female' => 2.4, 'unit' => 'µg'],
    ],
];
