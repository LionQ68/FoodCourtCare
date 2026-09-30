<?php

namespace Tests\Unit;

use App\Services\ThaiFcdClient;
use PHPUnit\Framework\Attributes\Test;
use Tests\TestCase;

class ThaiFcdClientTest extends TestCase
{
    #[Test]
    public function it_parses_identity_and_keeps_not_analysed_values_null(): void
    {
        $html = <<<'HTML'
        <html><body>
        <table><tbody>
          <tr><td>Food Code:</td><td>G73</td></tr>
          <tr><td>Thai name:</td><td>ปลาดุกด้าน, สด</td></tr>
          <tr><td>English name:</td><td>Batrachian walking catfish, raw</td></tr>
          <tr><td>Scientific name:</td><td>Clarias batrachus</td></tr>
        </tbody></table>
        <table><thead><tr><td>Nutrient</td></tr></thead><tbody>
          <tr><td>Energy, by calculation</td><td>ENERC</td><td>Calculated</td><td>kcal</td><td>112</td><td>Calculated</td><td>-</td><td>-</td><td>-</td><td>-</td><td></td><td>01/10/2015</td></tr>
          <tr><td>Sugars, total</td><td>SUGAR</td><td>AOAC</td><td>g</td><td>-</td><td></td><td>-</td><td>-</td><td>-</td><td>-</td><td></td><td></td></tr>
        </tbody></table>
        </body></html>
        HTML;

        $client = app(ThaiFcdClient::class);
        $food = $client->parseFoodHtml($html, '1094');

        $this->assertSame('G73', $food['food_code']);
        $this->assertSame('ปลาดุกด้าน, สด', $food['name_th']);
        $this->assertSame('Batrachian walking catfish, raw', $food['name']);
        $this->assertSame(112.0, $food['nutrients']['ENERC']['value']);
        $this->assertNull($food['nutrients']['SUGAR']['value']);
        $this->assertSame('not_analysed', $client->selectedNutrients($food)['sugar']['status']);
    }

    #[Test]
    public function configured_nutrient_set_contains_exactly_twenty_six_values(): void
    {
        $nutrients = collect(config('thaifcd.nutrients'));

        $this->assertCount(26, $nutrients);
        $this->assertSame(26, $nutrients->pluck('code')->unique()->count());
        $this->assertContains('dietary_fiber', $nutrients->pluck('code')->all());
        $this->assertContains('vitamin_b12', $nutrients->pluck('code')->all());
    }
}
