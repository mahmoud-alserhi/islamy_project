$ErrorActionPreference = 'Stop'
$url = 'https://raw.githubusercontent.com/mohammed-2-5/islamic-library-data/master/tafseer/muyassar.json'
$size = 2754275
$chunkSize = 100000
$directory = 'assets/data/tafseer/chunks'
New-Item -ItemType Directory -Force $directory | Out-Null
$ranges = 0..([Math]::Ceiling($size / $chunkSize) - 1)
$ranges | ForEach-Object -Parallel {
    $start = $_ * 100000
    $end = [Math]::Min($start + 99999, 2754274)
    $path = "assets/data/tafseer/chunks/$_.bin"
    if ((Test-Path $path) -and ((Get-Item $path).Length -eq ($end - $start + 1))) { return }
    $response = Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/mohammed-2-5/islamic-library-data/master/tafseer/muyassar.json' -Headers @{ Range = "bytes=$start-$end" } -TimeoutSec 30
    if ($response.StatusCode -ne 206 -or $response.RawContentLength -ne ($end - $start + 1)) { throw "Invalid range $_" }
    [IO.File]::WriteAllBytes($path, $response.Content)
} -ThrottleLimit 8
$output = [IO.File]::Create('assets/data/tafseer/muyassar.json')
try {
    foreach ($index in $ranges) {
        $bytes = [IO.File]::ReadAllBytes("$directory/$index.bin")
        $output.Write($bytes, 0, $bytes.Length)
    }
} finally { $output.Dispose() }
$data = Get-Content 'assets/data/tafseer/muyassar.json' -Raw -Encoding UTF8 | ConvertFrom-Json
"Bytes: $((Get-Item 'assets/data/tafseer/muyassar.json').Length); entries: $($data.Count)"
