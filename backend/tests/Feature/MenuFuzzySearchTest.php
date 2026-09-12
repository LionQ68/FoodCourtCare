<?php

namespace Tests\Feature;

use App\Models\VendorMenu;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class MenuFuzzySearchTest extends TestCase
{
    use RefreshDatabase;

    private function menu(string $name, bool $available = true, string $approval = 'approved'): VendorMenu
    {
        $menu = VendorMenu::factory()->create([
            'is_available' => $available,
            'approval_status' => $approval,
        ]);
        $menu->food->update(['name' => $name]);

        return $menu;
    }

    public function test_public_search_tolerates_a_typo_and_ranks_the_closest_menu_first(): void
    {
        $closest = $this->menu('ข้าวกะเพราหมูสับ');
        $this->menu('ข้าวผัดหมู');

        $response = $this->getJson('/api/menus/search?q='.urlencode('ข้าวกะเพาหมูสับ'))
            ->assertOk();

        $response->assertJsonPath('data.0.id', $closest->id)
            ->assertJsonPath('data.0.name', 'ข้าวกะเพราหมูสับ')
            ->assertJsonPath('search.mode', 'fuzzy');
    }

    public function test_public_search_hides_unavailable_and_unapproved_menus(): void
    {
        $visible = $this->menu('ข้าวกะเพราหมูสับพร้อมไข่ดาว');
        $unavailable = $this->menu('ข้าวกะเพราหมูสับ', false);
        $pending = $this->menu('ข้าวกะเพราหมูสับสูตรพิเศษ', true, 'pending');

        $response = $this->getJson('/api/menus/search?q='.urlencode('กะเพราหมูสับ'))
            ->assertOk();

        $ids = collect($response->json('data'))->pluck('id');
        $this->assertTrue($ids->contains($visible->id));
        $this->assertFalse($ids->contains($unavailable->id));
        $this->assertFalse($ids->contains($pending->id));
    }
}
