<#
.\yayinla.ps1 -Uygulama sesli-komut -Surum 1.1 -Kod 2 -Dosya @{android='..\SesliKomut.apk'; quest='..\SesliKomut-Quest.zip'} -Notlar 'Otomatik güncelleme eklendi.'
.\yayinla.ps1 -Uygulama hey-claude -Surum 0.1.0 -Dosya .\HeyClaude-Windows.zip
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateScript({ $_ -cmatch '\A[a-z0-9-]+\z' })]
    [string]$Uygulama,

    [Parameter(Mandatory)]
    [ValidatePattern('\A[0-9]+(?:\.[0-9]+)+\z')]
    [string]$Surum,

    [Parameter(Mandatory)]
    [object]$Dosya,

    [int]$Kod,
    [string]$Notlar = '',
    [switch]$Kuru,
    [switch]$GizliTaramayiAtla
)

$ErrorActionPreference = 'Stop'

function Invoke-Checked {
    param([string]$Command, [string[]]$Arguments)
    # git/gh uyarıları (ör. satır sonu) stderr'e yazar; hata yalnızca çıkış kodundan anlaşılır.
    $ErrorActionPreference = 'Continue'
    & $Command @Arguments 2>&1 | ForEach-Object { if ($_ -is [System.Management.Automation.ErrorRecord]) { Write-Host $_.ToString() } else { $_ } }
    if ($LASTEXITCODE -ne 0) {
        throw "$Command $($Arguments -join ' ') başarısız oldu (çıkış kodu $LASTEXITCODE)."
    }
}

function Format-Json {
    param($Value, [int]$Level = 0)

    $indent = '  ' * $Level
    $childIndent = '  ' * ($Level + 1)
    if ($Value -is [pscustomobject]) {
        $properties = [ordered]@{}
        foreach ($property in $Value.PSObject.Properties) {
            $properties.Add($property.Name, $property.Value)
        }
        $Value = $properties
    }

    if ($Value -is [System.Collections.IDictionary]) {
        if ($Value.Count -eq 0) { return '{}' }
        $lines = foreach ($key in $Value.Keys) {
            $name = ConvertTo-Json -InputObject ([string]$key) -Compress
            $formatted = Format-Json -Value $Value[$key] -Level ($Level + 1)
            "$childIndent$($name): $formatted"
        }
        return "{`n$($lines -join ",`n")`n$indent}"
    }

    if ($Value -is [array]) {
        if ($Value.Count -eq 0) { return '[]' }
        $lines = foreach ($item in $Value) {
            $childIndent + (Format-Json -Value $item -Level ($Level + 1))
        }
        return "[`n$($lines -join ",`n")`n$indent]"
    }

    ConvertTo-Json -InputObject $Value -Compress
}

function Invoke-SecretScan {
    param([System.IO.FileInfo[]]$Files)

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $latin1 = [Text.Encoding]::GetEncoding(28591)
    $patterns = [ordered]@{
        Groq = '(?<![A-Za-z0-9])gsk_[A-Za-z0-9]{20,}'
        Anthropic = '(?<![A-Za-z0-9])sk-ant-[A-Za-z0-9_-]{20,}'
        OpenAI = '(?<![A-Za-z0-9])sk-[A-Za-z0-9_-]{20,}'
        'GitHub PAT' = '(?<![A-Za-z0-9])ghp_[A-Za-z0-9]{30,}'
        'GitHub fine-grained PAT' = 'github_pat_[A-Za-z0-9_]{30,}'
        'Google API' = '(?<![A-Za-z0-9])AIza[0-9A-Za-z_-]{35}'
        'Özel anahtar' = '-----BEGIN [A-Z ]*PRIVATE KEY-----'
        JWT = 'eyJ[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{20,}\.'
        'Kişisel yol' = 'C:\\Users\\[^\\]+\\'
    }
    $blocked = $false
    $scanned = 0
    foreach ($file in $Files) {
        if ($file.Extension -notin @('.zip', '.apk')) { continue }

        $archive = [IO.Compression.ZipFile]::OpenRead($file.FullName)
        try {
            foreach ($entry in $archive.Entries) {
                $name = $entry.FullName.Replace('\', '/')
                $location = "$($file.Name) / $name"
                if ($file.Extension -eq '.zip') {
                    $leaf = ($name.TrimEnd('/') -split '/')[-1]
                    if ($name -match '(?:^|/)\.git(?:/|$)' -or
                        $leaf -match '^(?:\.env(?:\..*)?|id_rsa.*|local\.properties|google-services\.json|credentials.*|secrets.*|.*\.(?:jks|keystore|pem|key|p12|pfx|log))$') {
                        Write-Warning "$location — yasaklı ZIP girdi adı."
                        $blocked = $true
                    }
                    if ($entry.Length -ge 2MB -or
                        $name -notmatch '\.(?:ps1|md|json|txt|py|ini|cfg|yaml|yml|properties|xml)$') { continue }
                } elseif ($name -notmatch '^(?:classes[^/]*\.dex$|assets/|res/raw/)') {
                    continue
                }
                if ($name.EndsWith('/')) { continue }

                $stream = $entry.Open()
                try {
                    $reader = [IO.StreamReader]::new($stream, $latin1, ($file.Extension -eq '.zip'))
                    try { $content = $reader.ReadToEnd() } finally { $reader.Dispose() }
                } finally {
                    $stream.Dispose()
                }

                foreach ($pattern in $patterns.Keys) {
                    $match = [regex]::Match($content, $patterns[$pattern])
                    if (-not $match.Success) { continue }

                    $prefix = $match.Value.Substring(0, 4)
                    Write-Warning "$location — $pattern (ilk 4 karakter: $prefix, eşleşme uzunluğu: $($match.Length))."
                    if ($pattern -ne 'Kişisel yol') { $blocked = $true }
                }
            }
        } finally {
            $archive.Dispose()
        }
        $scanned++
    }

    if ($blocked) { throw 'Gizli bilgi taraması yayını durdurdu.' }
    Write-Host "Gizli bilgi taraması tamamlandı. Taranan ZIP/APK: $scanned. Engelleyici bulgu yok."
}

$repo = 'KaanEnnes/kaanai-indir'
$tag = "$Uygulama-v$Surum"
$title = "$Uygulama $Surum"
$utf8 = New-Object Text.UTF8Encoding $false
$validTypes = @('android', 'windows', 'quest')
$extensionTypes = @{ '.apk' = 'android'; '.exe' = 'windows'; '.msi' = 'windows'; '.zip' = 'windows' }
$allowedExtensions = @{
    android = @('.apk')
    windows = @('.exe', '.msi', '.zip')
    quest = @('.zip', '.apk')
}

Push-Location -LiteralPath $PSScriptRoot
try {
    $paths = [ordered]@{}
    if ($Dosya -is [System.Collections.IDictionary]) {
        foreach ($key in $Dosya.Keys) {
            $type = ([string]$key).ToLowerInvariant()
            if ($type -notin $validTypes) { throw "Geçersiz dosya türü: $key" }
            if ($paths.Contains($type)) { throw "Bir tür için yalnızca bir dosya verilebilir: $type" }
            $paths.Add($type, $Dosya[$key])
        }
    } else {
        foreach ($path in @($Dosya)) {
            if ($path -isnot [string]) { throw 'Dosya yolu metin olmalıdır.' }
            $extension = [IO.Path]::GetExtension($path)
            if (-not $extension -or -not $extensionTypes.ContainsKey($extension)) {
                throw "Geçersiz dosya uzantısı: $path. Yalnızca .apk, .exe, .msi ve .zip kabul edilir."
            }
            $type = $extensionTypes[$extension]
            if ($paths.Contains($type)) { throw "Bir tür için yalnızca bir dosya verilebilir: $type" }
            $paths.Add($type, $path)
        }
    }
    if ($paths.Count -eq 0) { throw 'En az bir dosya verin.' }

    $files = [ordered]@{}
    $names = @{}
    foreach ($type in $validTypes) {
        if (-not $paths.Contains($type)) { continue }
        $path = $paths[$type]
        if ($path -isnot [string] -or -not (Test-Path -LiteralPath $path -PathType Leaf)) {
            throw "Dosya bulunamadı ($type): $path"
        }
        $file = Get-Item -LiteralPath $path -Force
        if ($file.Extension -notin $allowedExtensions[$type]) {
            throw "Dosya uzantısı $type türüyle uyumsuz: $($file.Name). İzin verilen uzantılar: $($allowedExtensions[$type] -join ', ')."
        }
        if ($file.Name -cnotmatch '\A[A-Za-z0-9][A-Za-z0-9._-]*\z') {
            throw "Geçersiz dosya adı: $($file.Name). Dosyayı SesliKomut-1.2.zip gibi yalnızca ASCII harf, rakam, nokta, alt çizgi ve kısa çizgiyle yeniden adlandırın. İlk karakter harf veya rakam olmalıdır."
        }
        if ($names.ContainsKey($file.Name)) { throw "Dosya adı birden fazla kez kullanıldı: $($file.Name)" }
        $names.Add($file.Name, $true)
        $files.Add($type, $file)
    }

    if ($GizliTaramayiAtla) {
        Write-Warning 'Gizli bilgi taraması -GizliTaramayiAtla ile atlandı.'
    } else {
        Invoke-SecretScan -Files @($files.Values)
    }

    Invoke-Checked gh @('auth', 'status', '--hostname', 'github.com') | Out-Host
    if (-not $Kuru) {
        $status = Invoke-Checked git @('status', '--porcelain')
        if ($status) { throw 'Depo temiz değil. Önce yerel değişiklikleri tamamlayın.' }
        Invoke-Checked git @('pull', '--ff-only')
    }
    $localTag = Invoke-Checked git @('tag', '--list', $tag)
    if ($localTag) { throw "Etiket zaten var: $tag" }
    $remoteTag = Invoke-Checked git @('ls-remote', '--tags', "https://github.com/$repo.git", "refs/tags/$tag")
    if ($remoteTag) { throw "GitHub etiketi zaten var: $tag" }

    $entry = [ordered]@{ surum = $Surum }
    if ($PSBoundParameters.ContainsKey('Kod')) { $entry.Add('kod', $Kod) }
    $hashes = [ordered]@{}
    $hashLines = foreach ($type in $files.Keys) {
        $file = $files[$type]
        $encodedName = [Uri]::EscapeDataString($file.Name)
        $entry.Add($type, "https://github.com/$repo/releases/download/$tag/$encodedName")
        $hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
        $hashes.Add($type, $hash)
        "$hash  $($file.Name)"
    }
    $entry.Add('sha256', $hashes)
    $entry.Add('notlar', $Notlar)
    $fence = [string][char]96 * 3
    $releaseNotes = (@($Notlar, '', 'SHA-256', $fence) + @($hashLines) + @($fence, '')) -join "`n"

    $jsonPath = Join-Path $PSScriptRoot 'surumler.json'
    $existing = ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($jsonPath, $utf8))
    if ($existing -isnot [pscustomobject]) { throw 'surumler.json bir JSON nesnesi içermelidir.' }

    $versions = [ordered]@{}
    foreach ($property in $existing.PSObject.Properties) {
        $versions.Add($property.Name, $property.Value)
    }
    $versions[$Uygulama] = $entry
    $json = Format-Json -Value $versions

    $assetPaths = @($files.Values | ForEach-Object { $_.FullName })
    if ($Kuru) {
        Write-Host "Release oluşturulacak: $repo / $tag / $title"
        foreach ($path in $assetPaths) { Write-Host "  $path" }
        Write-Host $releaseNotes
        Write-Host "surumler.json güncellenecek, '$title' commit'i oluşturulacak ve git push çalışacak."
        Write-Host 'Yeni surumler.json:'
        Write-Output $json
    } else {
        $notesPath = [IO.Path]::GetTempFileName()
        try {
            [IO.File]::WriteAllText($notesPath, $releaseNotes, $utf8)
            $releaseArgs = @('release', 'create', $tag) + $assetPaths +
                @('-R', $repo, '--title', $title, '--notes-file', $notesPath)
            Invoke-Checked gh $releaseArgs
        } finally {
            Remove-Item -LiteralPath $notesPath -Force
        }

        try {
            $release = Invoke-Checked gh @('release', 'view', $tag, '-R', $repo, '--json', 'assets') |
                ConvertFrom-Json
            foreach ($name in $names.Keys) {
                if ($name -cnotin $release.assets.name) {
                    throw "Release dosyası beklenen adla bulunamadı: $name"
                }
            }
            [IO.File]::WriteAllText($jsonPath, $json + "`n", $utf8)
            Invoke-Checked git @('add', '--', 'surumler.json')
            Invoke-Checked git @('commit', '-m', $title)
        } catch {
            throw "Release $tag mevcut, ancak surumler.json GitHub'a gönderilmedi. Dosyaları ve yerel git durumunu kontrol edin, ardından JSON değişikliğini commit edip push edin. Ayrıntı: $_"
        }

        try {
            Invoke-Checked git @('push')
        } catch {
            throw "Release $tag mevcut, ancak git push başarısız oldu. surumler.json güncellemesi yerel commit'te hazır. Push hatasını giderip git push komutunu yeniden çalıştırın. Ayrıntı: $_"
        }
    }

    Write-Host 'İndirme adresleri:'
    foreach ($type in $files.Keys) { Write-Host "  $($type): $($entry[$type])" }
} finally {
    Pop-Location
}
