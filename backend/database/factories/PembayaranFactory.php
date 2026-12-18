<?php

namespace Database\Factories;

use App\Models\Pembayaran;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * pesanan_id dan gross_amount diisi pemanggil agar sesuai dengan pesanannya.
 *
 * @extends Factory<Pembayaran>
 */
class PembayaranFactory extends Factory
{
    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'order_id' => 'ZNV-'.fake()->unique()->numerify('########'),
            'snap_token' => fake()->uuid(),
            'redirect_url' => 'https://app.sandbox.midtrans.com/snap/v4/redirection/'.fake()->uuid(),
            'gross_amount' => fake()->numberBetween(100000, 5000000),
            'status' => 'pending',
        ];
    }
}
