<?php

require_once __DIR__ . '/../src/Portcullis.php';

use Portcullis\Portcullis;

$pass = 0;
$fail = 0;

function assertPort(string $dir, int $expected, int $min = 3000, int $max = 9999): void
{
    global $pass, $fail;
    $actual = Portcullis::getPort($dir, $min, $max);
    if ($actual === $expected) {
        $pass++;
        echo "PASS: getPort(\"$dir\", $min, $max) === $expected\n";
    } else {
        $fail++;
        echo "FAIL: getPort(\"$dir\", $min, $max) expected $expected, got $actual\n";
    }
}

// Default range 3000-9999
assertPort("", 9865);
assertPort("/", 5905);
assertPort("/tmp", 3897);
assertPort("/home/user/project", 6709);
assertPort("/home/user/api", 5852);
assertPort("/home/user/web", 5471);
assertPort("/app", 6125);
assertPort("/workspace/frontend", 9080);
assertPort("/workspace/backend", 3097);

// Custom range
assertPort("/tmp", 4897, 4000, 4999);

echo "\nResults: $pass passed, $fail failed\n";
exit($fail > 0 ? 1 : 0);
