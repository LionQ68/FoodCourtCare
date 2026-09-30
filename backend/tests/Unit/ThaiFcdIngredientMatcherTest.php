<?php

namespace Tests\Unit;

use App\Services\ThaiFcdClient;
use App\Services\ThaiFcdIngredientMatcher;
use PHPUnit\Framework\Attributes\Test;
use Tests\TestCase;

class ThaiFcdIngredientMatcherTest extends TestCase
{
    #[Test]
    public function raw_equivalent_scores_higher_than_a_cooked_mixed_dish(): void
    {
        $matcher = new ThaiFcdIngredientMatcher(app(ThaiFcdClient::class));

        $raw = $matcher->score('Chicken Thigh', 'Chicken, thigh, raw');
        $dish = $matcher->score('Chicken Thigh', 'Rice cooked with chicken thigh');

        $this->assertGreaterThan(0.84, $raw);
        $this->assertLessThan($raw, $dish);
    }

    #[Test]
    public function reversed_food_names_are_treated_as_the_same_token_set(): void
    {
        $matcher = new ThaiFcdIngredientMatcher(app(ThaiFcdClient::class));

        $this->assertGreaterThan(
            0.84,
            $matcher->score('Oyster Sauce', 'Sauce, oyster')
        );
    }

    #[Test]
    public function unspecified_species_or_parts_are_penalized(): void
    {
        $matcher = new ThaiFcdIngredientMatcher(app(ThaiFcdClient::class));

        $this->assertLessThan(0.84, $matcher->score('Squid', 'Squid, splendid, raw'));
        $this->assertLessThan(0.84, $matcher->score('Spring Onion', 'Spring onion, flower, raw'));
    }
}
