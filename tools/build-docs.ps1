# Markdown -> HTML builder (UTF-8, link & image fix)
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not (Test-Path (Join-Path $Root 'index.html'))) { $Root = Split-Path -Parent $PSScriptRoot }
$OutDir = Join-Path $Root 'pages'
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

function Escape-Html([string]$t) {
    if ($null -eq $t) { return '' }
    return [System.Net.WebUtility]::HtmlEncode($t)
}

function Linkify-PlainText([string]$text) {
    if ($text -match '<a |<img |href=') { return $text }
    $text = [regex]::Replace($text, '(?<![\w/"''=])(https?://[^\s<>\)]+)', '<a href="$1" target="_blank" rel="noopener">$1</a>')
    return $text
}

function Apply-Inline([string]$text) {
    $text = [regex]::Replace($text, '!\[([^\]]*)\]\(([^)]+)\)', '<img src="$2" alt="$1" loading="lazy">')
    $text = [regex]::Replace($text, '\[([^\]]+)\]\(([^)]+)\)', '<a href="$2">$1</a>')
    $text = [regex]::Replace($text, '\*\*(.+?)\*\*', '<strong>$1</strong>')
    $text = [regex]::Replace($text, '\*(.+?)\*', '<em>$1</em>')
    $text = [regex]::Replace($text, '`([^`]+)`', '<code>$1</code>')
    $text = $text -replace ':book:', '&#128218;'
    $text = $text -replace ':tv:', '&#128250;'
    $text = $text -replace ':globe_with_meridians:', '&#127760;'
    $text = $text -replace ':mortar_board:', '&#127891;'
    return (Linkify-PlainText $text)
}

function Parse-TableRow([string]$line) {
    $cells = ($line.Trim() -replace '^\|', '' -replace '\|$', '').Split('|') | ForEach-Object { $_.Trim() }
    return ,$cells
}

function Is-TableSeparator([string]$line) {
    return $line -match '^\|[\s\-:|]+\|$'
}

function Convert-Markdown([string]$md) {
    $lines = $md -split "`r?`n"
    $out = New-Object System.Collections.Generic.List[string]
    $inCode = $false
    $inUl = $false
    $inOl = $false
    $inBlockquote = $false

    function Close-Lists {
        param($o, [ref]$ul, [ref]$ol)
        if ($ul.Value) { $o.Add('</ul>'); $ul.Value = $false }
        if ($ol.Value) { $o.Add('</ol>'); $ol.Value = $false }
    }

    for ($i = 0; $i -lt $lines.Count; $i++) {
        $line = $lines[$i]

        if ($line -match '^\|(.+)\|$' -and ($i + 1) -lt $lines.Count -and (Is-TableSeparator $lines[$i + 1])) {
            Close-Lists $out ([ref]$inUl) ([ref]$inOl)
            if ($inBlockquote) { $out.Add('</blockquote>'); $inBlockquote = $false }
            $headerCells = Parse-TableRow $line
            $out.Add('<table class="doc-table"><thead><tr>')
            foreach ($cell in $headerCells) {
                $out.Add("<th>$(Apply-Inline $cell)</th>")
            }
            $out.Add('</tr></thead><tbody>')
            $i += 2
            while ($i -lt $lines.Count -and $lines[$i] -match '^\|(.+)\|$') {
                $rowCells = Parse-TableRow $lines[$i]
                $out.Add('<tr>')
                foreach ($cell in $rowCells) {
                    $out.Add("<td>$(Apply-Inline $cell)</td>")
                }
                $out.Add('</tr>')
                $i++
            }
            $i--
            $out.Add('</tbody></table>')
            continue
        }

        if ($line -match '^```(\w*)$') {
            Close-Lists $out ([ref]$inUl) ([ref]$inOl)
            if ($inBlockquote) { $out.Add('</blockquote>'); $inBlockquote = $false }
            if (-not $inCode) { $inCode = $true; $out.Add('<pre><code>') }
            else { $inCode = $false; $out.Add('</code></pre>') }
            continue
        }
        if ($inCode) { $out.Add((Escape-Html $line)); continue }

        if ($line -match '^\s*<(h[1-6]|p|div|details|summary|table|tr|td|th|ul|ol|li|hr|br|img|a|span|html|head|body)\b' -or
            $line -match '^<a name=' -or $line -match '^<p ' -or $line -match '^<img ' -or $line -match '^<h[1-6]') {
            Close-Lists $out ([ref]$inUl) ([ref]$inOl)
            if ($inBlockquote) { $out.Add('</blockquote>'); $inBlockquote = $false }
            $out.Add($line)
            continue
        }

        if ($line -match '^---\s*$') {
            Close-Lists $out ([ref]$inUl) ([ref]$inOl)
            if ($inBlockquote) { $out.Add('</blockquote>'); $inBlockquote = $false }
            $out.Add('<hr>')
            continue
        }

        if ($line -match '^>\s?(.*)$') {
            Close-Lists $out ([ref]$inUl) ([ref]$inOl)
            if (-not $inBlockquote) { $out.Add('<blockquote>'); $inBlockquote = $true }
            $inner = Apply-Inline $Matches[1]
            if ($inner -match '^#{1,6}\s') {
                $inner = $inner -replace '^#{6}\s+(.+)$', '<h6>$1</h6>'
                $inner = $inner -replace '^#{5}\s+(.+)$', '<h5>$1</h5>'
                $inner = $inner -replace '^#{4}\s+(.+)$', '<h4>$1</h4>'
                $inner = $inner -replace '^#{3}\s+(.+)$', '<h3>$1</h3>'
                $inner = $inner -replace '^#{2}\s+(.+)$', '<h2>$1</h2>'
                $inner = $inner -replace '^#{1}\s+(.+)$', '<h1>$1</h1>'
            }
            $out.Add("<p>$inner</p>")
            continue
        } elseif ($inBlockquote) {
            $out.Add('</blockquote>')
            $inBlockquote = $false
        }

        if ($line -match '^#{6}\s+(.+)$') { Close-Lists $out ([ref]$inUl) ([ref]$inOl); $out.Add("<h6>$(Apply-Inline $Matches[1])</h6>"); continue }
        if ($line -match '^#{5}\s+(.+)$') { Close-Lists $out ([ref]$inUl) ([ref]$inOl); $out.Add("<h5>$(Apply-Inline $Matches[1])</h5>"); continue }
        if ($line -match '^#{4}\s+(.+)$') { Close-Lists $out ([ref]$inUl) ([ref]$inOl); $out.Add("<h4>$(Apply-Inline $Matches[1])</h4>"); continue }
        if ($line -match '^#{3}\s+(.+)$') { Close-Lists $out ([ref]$inUl) ([ref]$inOl); $out.Add("<h3>$(Apply-Inline $Matches[1])</h3>"); continue }
        if ($line -match '^#{2}\s+(.+)$') { Close-Lists $out ([ref]$inUl) ([ref]$inOl); $out.Add("<h2>$(Apply-Inline $Matches[1])</h2>"); continue }
        if ($line -match '^#\s+(.+)$') { Close-Lists $out ([ref]$inUl) ([ref]$inOl); $out.Add("<h1>$(Apply-Inline $Matches[1])</h1>"); continue }

        if ($line -match '^[-*+]\s+(.+)$') {
            if ($inOl) { $out.Add('</ol>'); $inOl = $false }
            if (-not $inUl) { $out.Add('<ul>'); $inUl = $true }
            $out.Add("<li>$(Apply-Inline $Matches[1])</li>")
            continue
        }

        if ($line -match '^\d+[\)\.]\s+(.+)$') {
            if ($inUl) { $out.Add('</ul>'); $inUl = $false }
            if (-not $inOl) { $out.Add('<ol>'); $inOl = $true }
            $out.Add("<li>$(Apply-Inline $Matches[1])</li>")
            continue
        }

        if ([string]::IsNullOrWhiteSpace($line)) {
            Close-Lists $out ([ref]$inUl) ([ref]$inOl)
            continue
        }

        if ($line -match '^(\s{4,}|\t)(.+)$') {
            Close-Lists $out ([ref]$inUl) ([ref]$inOl)
            $out.Add("<pre class=""cmd""><code>$(Escape-Html $Matches[2])</code></pre>")
            continue
        }

        Close-Lists $out ([ref]$inUl) ([ref]$inOl)
        $out.Add("<p>$(Apply-Inline $line)</p>")
    }

    Close-Lists $out ([ref]$inUl) ([ref]$inOl)
    if ($inBlockquote) { $out.Add('</blockquote>') }
    if ($inCode) { $out.Add('</code></pre>') }
    return ($out -join "`n")
}

function Fix-Links([string]$html) {
    $map = @{
        'SiberGuvenlik.md' = 'siber-guvenlik.html'
        'Wsl_Uzerinde_Kali.md' = 'wsl-uzerinde-kali.html'
        'Docker_Uzerinde_Kali.md' = 'docker-uzerinde-kali.html'
        'Distrobox_Ile_Kali.md' = 'distrobox-ile-kali.html'
        'Network_Baslangic.md' = 'network-baslangic.html'
        'CV_Challenge.md' = 'cv-challenge.html'
        'yazilim.md' = 'yazilim.html'
        'BaglantilarVeBilgiler.md' = 'baglantilar-ve-bilgiler.html'
        'README.md' = 'readme.html'
    }

    foreach ($k in $map.Keys) {
        $slug = $map[$k]
        $base = $k -replace '\.md$', ''
        $html = $html -replace "https://github\.com/LuNiZz/siber-guvenlik-sss/blob/master/Belgeler/Dokumanlar/$([regex]::Escape($k))", $slug
        $html = $html -replace "https://github\.com/LuNiZz/siber-guvenlik-sss/blob/master/Belgeler/$([regex]::Escape($k))", $slug
        $html = $html -replace "https://github\.com/LuNiZz/siber-guvenlik-sss/blob/master/Belgeler/Dokumanlar/$([regex]::Escape($base))", $slug
        $html = $html -replace "https://github\.com/LuNiZz/siber-guvenlik-sss/blob/master/Belgeler/$([regex]::Escape($base))", $slug
    }

    foreach ($k in $map.Keys) {
        $html = $html -replace [regex]::Escape($k), $map[$k]
    }

    $html = $html -replace 'href="([^"]+)\.html\.html([^"]*)"', 'href="$1.html$2"'
    $html = $html -replace 'href="sss\.lunizz\.com"', 'href="https://sss.lunizz.com"'
    return $html
}

function Write-DocPage([string]$title, [string]$body, [string]$outPath) {
    $safeTitle = Escape-Html $title
    $html = @"
<!DOCTYPE html>
<html lang="tr">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>$safeTitle - Egitim Yolu</title>
    <link rel="stylesheet" href="../css/doc.css">
</head>
<body>
    <header class="doc-header">
        <div class="doc-header-inner">
            <a href="../index.html" class="doc-back">&larr; Ana Sayfaya Don</a>
            <h1 class="doc-page-title">$safeTitle</h1>
        </div>
    </header>
    <main class="doc-main">
        <article class="doc-content prose">
$body
        </article>
    </main>
    <footer class="doc-footer">
        <p>sirKAPTAN &middot; Egitim Yolu</p>
    </footer>
    <script src="../js/doc-page.js"></script>
</body>
</html>
"@
    $utf8 = New-Object System.Text.UTF8Encoding $true
    [System.IO.File]::WriteAllText($outPath, $html, $utf8)
}

$docs = @(
    @{ src = 'ss link\README.md'; out = 'readme.html'; title = 'SSS ve Kaynaklar' },
    @{ src = 'ss link\Belgeler\yazilim.md'; out = 'yazilim.html'; title = 'Yazilim SSS' },
    @{ src = 'ss link\Belgeler\BaglantilarVeBilgiler.md'; out = 'baglantilar-ve-bilgiler.html'; title = 'Kaynak Havuzu' },
    @{ src = 'ss link\Belgeler\Dokumanlar\SiberGuvenlik.md'; out = 'siber-guvenlik.html'; title = 'Siber Guvenlik' },
    @{ src = 'ss link\Belgeler\Dokumanlar\Wsl_Uzerinde_Kali.md'; out = 'wsl-uzerinde-kali.html'; title = 'WSL Uzerinde Kali' },
    @{ src = 'ss link\Belgeler\Dokumanlar\Docker_Uzerinde_Kali.md'; out = 'docker-uzerinde-kali.html'; title = 'Docker Uzerinde Kali' },
    @{ src = 'ss link\Belgeler\Dokumanlar\Distrobox_Ile_Kali.md'; out = 'distrobox-ile-kali.html'; title = 'Distrobox ile Kali' },
    @{ src = 'ss link\Belgeler\Dokumanlar\Network_Baslangic.md'; out = 'network-baslangic.html'; title = 'Network Baslangic' },
    @{ src = 'ss link\Belgeler\Dokumanlar\CV_Challenge.md'; out = 'cv-challenge.html'; title = 'CV Challenge' }
)

foreach ($doc in $docs) {
    $srcPath = Join-Path $Root $doc.src
    $md = [System.IO.File]::ReadAllText($srcPath, [System.Text.Encoding]::UTF8)
    $body = Fix-Links (Convert-Markdown $md)
    $outPath = Join-Path $OutDir $doc.out
    Write-DocPage $doc.title $body $outPath
    Write-Host "Built: $($doc.out)"
}
Write-Host 'Done.'
