<?php

namespace Tests\Unit;

use App\Services\AnamaiThaiFcdClient;
use PHPUnit\Framework\Attributes\Test;
use Tests\TestCase;

class AnamaiThaiFcdClientTest extends TestCase
{
    #[Test]
    public function it_parses_search_results_and_food_values(): void
    {
        $client = app(AnamaiThaiFcdClient::class);
        $search = <<<'HTML'
        <table class="table mydatatable"><tbody><tr>
          <td>กะเพราขาว, ใบ (Holy basil/Sacred basil, white)</td><td>ผักและผลิตภัณฑ์</td><td>Foundation Foods</td><td>32</td>
          <td><a href="view.php?fID=04015">รายละเอียด</a></td>
        </tr></tbody></table>
        HTML;
        $food = <<<'HTML'
        <table><thead><th><h3>กะเพราขาว, ใบ (Holy basil/Sacred basil, white)</h3></th></thead></table>
        <table id="view-table"><tbody>
          <tr><td>Energy</td><td id="energy">32</td><td>kcal</td></tr>
          <tr><td>Selenium</td><td id="selenium">tr</td><td>µg</td></tr>
        </tbody></table>
        HTML;

        $results = $client->parseSearchHtml($search);
        $detail = $client->parseFoodHtml($food, '04015');

        $this->assertSame('04015', $results[0]['food_id']);
        $this->assertSame('ผักและผลิตภัณฑ์', $results[0]['food_group']);
        $this->assertSame('กะเพราขาว, ใบ', $detail['name_th']);
        $this->assertSame('Holy basil/Sacred basil, white', $detail['name']);
        $this->assertSame(32.0, $detail['nutrients']['energy']['value']);
        $this->assertNull($detail['nutrients']['selenium']['value']);

        $selected = $client->selectedNutrients($detail);
        $this->assertSame(32.0, $selected['energy']['value']);
        $this->assertSame('available', $selected['energy']['status']);
        $this->assertSame('trace', $selected['selenium']['status']);
        $this->assertSame('not_analysed', $selected['protein']['status']);
    }
}
