<?php

namespace App\Http\Requests;

use App\Support\Respons;
use Illuminate\Contracts\Validation\Validator;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\Exceptions\HttpResponseException;

class UnggahBuktiBayarRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Klien sudah memperkecil foto (lebar maks. 1280 px); batas 2 MB menjaga
     * penyimpanan bila ada klien yang mengirim foto asli dari kamera.
     *
     * @return array<string, array<int, string>|string>
     */
    public function rules(): array
    {
        return [
            'bukti' => ['required', 'file', 'image', 'mimes:jpg,jpeg,png,webp', 'max:2048'],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'bukti.required' => 'Foto bukti transfer wajib dilampirkan',
            'bukti.image' => 'Bukti transfer harus berupa gambar',
            'bukti.mimes' => 'Format bukti harus JPG, PNG, atau WEBP',
            'bukti.max' => 'Ukuran bukti maksimal 2 MB',
        ];
    }

    protected function failedValidation(Validator $validator): void
    {
        throw new HttpResponseException(
            Respons::gagal('Bukti transfer tidak valid', 422, $validator->errors()->toArray())
        );
    }
}
