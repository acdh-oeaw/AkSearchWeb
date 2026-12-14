<?php

declare(strict_types=1);

$manifestPath = $argv[1] ?? '';
if ($manifestPath === '' || !is_file($manifestPath) || !is_readable($manifestPath)) {
    fwrite(STDERR, "Usage: php update-vufind-dependencies.php /path/to/vufind/composer.json\n");
    exit(2);
}

try {
    $manifest = json_decode(file_get_contents($manifestPath), true, 512, JSON_THROW_ON_ERROR);
} catch (JsonException $exception) {
    fwrite(STDERR, "Could not parse VuFind Composer manifest: {$exception->getMessage()}\n");
    exit(1);
}

if (($manifest['name'] ?? null) !== 'vufind/vufind') {
    fwrite(STDERR, "Unexpected Composer package in {$manifestPath}\n");
    exit(1);
}

$updates = [
    'require' => [
        'guzzlehttp/guzzle' => ['7.10.0', '7.18.0'],
        'laminas/laminas-cache' => ['3.13.0', '3.14.2'],
        'laminas/laminas-diactoros' => ['3.8.0', '3.9.1'],
        'laminas/laminas-http' => ['2.22.0', '2.23.2'],
        'league/commonmark' => ['2.7.1', '2.10.12'],
        'symfony/mailer' => ['7.4.12', '7.4.26'],
        'symfony/yaml' => ['6.4.40', '6.4.51'],
    ],
    'require-dev' => [
        'squizlabs/php_codesniffer' => ['4.0.1', '4.0.4'],
    ],
];

foreach ($updates as $section => $packages) {
    foreach ($packages as $package => [$expectedVersion, $targetVersion]) {
        $currentVersion = $manifest[$section][$package] ?? null;
        if (!in_array($currentVersion, [$expectedVersion, $targetVersion], true)) {
            fwrite(STDERR, sprintf(
                "Unexpected %s version for %s: expected %s or %s, found %s\n",
                $section,
                $package,
                $expectedVersion,
                $targetVersion,
                is_string($currentVersion) ? $currentVersion : 'missing'
            ));
            exit(1);
        }
        $manifest[$section][$package] = $targetVersion;
    }
}

try {
    $updatedManifest = json_encode($manifest, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_THROW_ON_ERROR) . "\n";
} catch (JsonException $exception) {
    fwrite(STDERR, "Could not encode updated VuFind Composer manifest: {$exception->getMessage()}\n");
    exit(1);
}

if (file_put_contents($manifestPath, $updatedManifest) === false) {
    fwrite(STDERR, "Could not write updated VuFind Composer manifest: {$manifestPath}\n");
    exit(1);
}
