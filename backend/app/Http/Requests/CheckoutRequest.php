<?php

namespace App\Http\Requests;

use App\Models\Kurir;
use App\Services\ServisWilayah;
use App\Support\Respons;
use Illuminate\Contracts\Validation\Validator;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Validation\Validator as ValidatorDasar;

class CheckoutRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'kota_id' => 'required|integer',
            'kurir_id' => 'required|integer|exists:kurir,id',
            'metode_pembayaran_id' => 'required|integer|exists:metode_pembayaran,id,aktif,1',
            'nama_penerima' => 'required|string|max:100',
            'alamat_penerima' => 'required|string|min:10|max:500',
            // Opsional: titik dari peta. Rentang kasar wilayah Indonesia.
            'lat_penerima' => 'nullable|numeric|between:-11.5,6.5|required_with:lng_penerima',
            'lng_penerima' => 'nullable|numeric|between:94.5,141.5|required_with:lat_penerima',
        ];
    }

    /**
     * Kota tujuan harus dikenal, dan kurir yang dipilih harus melayani zona kota itu.
     *
     * @return array<int, callable>
     */
    public function after(ServisWilayah $servisWilayah): array
    {
        return [
            function (ValidatorDasar $validator) use ($servisWilayah): void {
                if ($validator->errors()->hasAny(['kota_id', 'kurir_id'])) {
                    return;
                }

                $kota = $servisWilayah->cari((int) $this->input('kota_id'));
                if ($kota === null) {
                    $validator->errors()->add('kota_id', 'Kota tujuan tidak dikenal');

                    return;
                }

                $kurir = Kurir::find((int) $this->input('kurir_id'));
                if ($kurir === null || ! $kurir->aktif || $kurir->zona !== $kota['zona']) {
                    $validator->errors()->add('kurir_id', "Kurir ini tidak melayani pengiriman ke {$kota['nama']}");
                }
            },
        ];
    }

    public function messages(): array
    {
        return [
            'kota_id.required' => 'Kota tujuan wajib dipilih',
            'kota_id.integer' => 'Kota tujuan tidak valid',
            'kurir_id.required' => 'Kurir pengiriman wajib dipilih',
            'kurir_id.exists' => 'Kurir pengiriman tidak valid',
            'metode_pembayaran_id.required' => 'Metode pembayaran wajib dipilih',
            'metode_pembayaran_id.exists' => 'Metode pembayaran tidak valid',
            'nama_penerima.required' => 'Nama penerima wajib diisi',
            'nama_penerima.max' => 'Nama penerima maksimal 100 karakter',
            'alamat_penerima.required' => 'Alamat penerima wajib diisi',
            'alamat_penerima.min' => 'Alamat penerima minimal 10 karakter',
            'alamat_penerima.max' => 'Alamat penerima maksimal 500 karakter',
            'lat_penerima.between' => 'Titik lokasi harus berada di wilayah Indonesia',
            'lng_penerima.between' => 'Titik lokasi harus berada di wilayah Indonesia',
            'lat_penerima.required_with' => 'Titik lokasi tidak lengkap',
            'lng_penerima.required_with' => 'Titik lokasi tidak lengkap',
        ];
    }

    protected function failedValidation(Validator $validator)
    {
        throw new HttpResponseException(
            Respons::gagal('Data yang dikirim tidak lengkap', 422, $validator->errors()->toArray())
        );
    }
}
