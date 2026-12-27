<?php

namespace App\Exceptions;

use RuntimeException;

/** Susunan pesanan tidak bisa dipenuhi. Pesannya boleh dibaca pengguna dan model. */
class RencanaDitolak extends RuntimeException {}
