<?php

namespace Portcullis;

class Portcullis
{
    public static function getPort(?string $dir = null, int $min = 3000, int $max = 9999): int
    {
        $dir = $dir ?? getcwd();
        $hash = sha1($dir);
        $value = hexdec(substr($hash, 0, 4));
        return ($value % ($max - $min + 1)) + $min;
    }
}
