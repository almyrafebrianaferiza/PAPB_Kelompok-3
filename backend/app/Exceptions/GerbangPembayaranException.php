<?php

namespace App\Exceptions;

use Exception;

/**
 * Payment gateway tidak dapat dihubungi, menolak permintaan, atau belum dikonfigurasi.
 */
class GerbangPembayaranException extends Exception {}
