# Full Set başlatıcı. Masaüstündeki "Full Set" kısayolu bunu çalıştırır.
# Her açılışta: 1) başlatıcının kendisini, 2) kısayol simgesini, 3) oyunun Windows sürümünü GitHub'daki en güncel hâline getirir, sonra oyunu açar.
$ErrorActionPreference = 'Stop'
$Root = Join-Path $env:LOCALAPPDATA 'FullSet'
$App = Join-Path $Root 'oyun'
$VerFile = Join-Path $Root 'surum.txt'
$Self = Join-Path $Root 'baslat.ps1'
$IconFile = Join-Path $Root 'fullset.ico'
$Raw = 'https://raw.githubusercontent.com/bogacavdar/tasoTidyUp/main'
$Api = 'https://api.github.com/repos/bogacavdar/tasoTidyUp/releases/tags/son-surum'
$UA = @{ 'User-Agent' = 'FullSet-Baslatici' }
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Add-Type -AssemblyName System.Windows.Forms, System.Drawing, System.IO.Compression.FileSystem
New-Item -ItemType Directory -Force -Path $Root | Out-Null

# 1) Başlatıcı kendini günceller (yeni hâli varsa onu çalıştırıp çıkar)
if (-not $env:FULLSET_GUNCEL) {
    try {
        $new = (Invoke-WebRequest -Uri "$Raw/tools/windows/baslat.ps1" -Headers $UA -UseBasicParsing -TimeoutSec 10).Content
        if ($new -is [byte[]]) { $new = [Text.Encoding]::UTF8.GetString($new) }
        $new = $new.TrimStart([char]0xFEFF)
        $old = if (Test-Path $Self) { [IO.File]::ReadAllText($Self).TrimStart([char]0xFEFF) } else { '' }
        if ($new.Length -gt 500 -and $new -ne $old -and $new.Contains('FullSet-Baslatici')) {
            [IO.File]::WriteAllText($Self, $new, (New-Object Text.UTF8Encoding($true)))
            $env:FULLSET_GUNCEL = '1'
            Start-Process -FilePath (Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe') -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', "`"$Self`"") -WindowStyle Hidden
            exit
        }
    } catch { }
}

# 2) Kısayol simgesi: oyunun taso simgesi, sabit bir dosyadan
try {
    $ico = Invoke-WebRequest -Uri "$Raw/icon.ico" -Headers $UA -UseBasicParsing -TimeoutSec 10
    $bytes = $ico.Content
    if ($bytes -is [byte[]] -and $bytes.Length -gt 1000) {
        $same = (Test-Path $IconFile) -and ([Convert]::ToBase64String([IO.File]::ReadAllBytes($IconFile)) -eq [Convert]::ToBase64String($bytes))
        if (-not $same) { [IO.File]::WriteAllBytes($IconFile, $bytes) }
    }
} catch { }
if (Test-Path $IconFile) {
    try {
        $sh = New-Object -ComObject WScript.Shell
        $changed = $false
        foreach ($desk in @([Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('CommonDesktopDirectory'))) {
            $path = Join-Path $desk 'Full Set.lnk'
            if (Test-Path $path) {
                $lnk = $sh.CreateShortcut($path)
                if ($lnk.IconLocation -ne "$IconFile,0") { $lnk.IconLocation = "$IconFile,0"; $lnk.Save(); $changed = $true }
            }
        }
        if ($changed) { Start-Process -FilePath 'ie4uinit.exe' -ArgumentList '-show' -WindowStyle Hidden -ErrorAction SilentlyContinue }
    } catch { }
}

# 3) Oyunun en güncel Windows sürümü
function Find-Exe {
    if (Test-Path $App) { Get-ChildItem -Path $App -Filter 'FullSet.exe' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1 }
}

$asset = $null
try {
    $rel = Invoke-RestMethod -Uri $Api -Headers $UA -TimeoutSec 15
    $asset = $rel.assets | Where-Object { $_.name -eq 'FullSet-Windows.zip' } | Select-Object -First 1
} catch { $asset = $null }

$current = if (Test-Path $VerFile) { (Get-Content $VerFile -Raw).Trim() } else { '' }
$exe = Find-Exe

if ($asset -and ($asset.updated_at -ne $current -or -not $exe)) {
    $zip = Join-Path $Root 'indirilen.zip'
    $form = New-Object Windows.Forms.Form
    $form.Text = 'Full Set'
    $form.Size = New-Object Drawing.Size(460, 150)
    $form.StartPosition = 'CenterScreen'
    $form.FormBorderStyle = 'FixedDialog'
    $form.MaximizeBox = $false
    if (Test-Path $IconFile) { try { $form.Icon = New-Object Drawing.Icon($IconFile) } catch { } }
    $label = New-Object Windows.Forms.Label
    $label.Text = 'Yeni sürüm indiriliyor...'
    $label.Location = New-Object Drawing.Point(20, 18)
    $label.Size = New-Object Drawing.Size(410, 22)
    $bar = New-Object Windows.Forms.ProgressBar
    $bar.Location = New-Object Drawing.Point(20, 48)
    $bar.Size = New-Object Drawing.Size(405, 24)
    $form.Controls.AddRange(@($label, $bar))

    $wc = New-Object Net.WebClient
    $wc.Headers.Add('User-Agent', 'FullSet-Baslatici')
    $script:done = $false
    $script:err = $null
    $wc.add_DownloadProgressChanged({ param($s, $e)
        $bar.Value = $e.ProgressPercentage
        $label.Text = 'Yeni sürüm indiriliyor... %{0}  ({1} / {2} MB)' -f $e.ProgressPercentage, [int]($e.BytesReceived / 1MB), [int]($e.TotalBytesToReceive / 1MB)
    })
    $wc.add_DownloadFileCompleted({ param($s, $e) $script:err = $e.Error; $script:done = $true; $form.Close() })
    $form.add_Shown({ $wc.DownloadFileAsync([Uri]$asset.browser_download_url, $zip) })
    $form.add_FormClosing({ if (-not $script:done) { $wc.CancelAsync() } })
    [void]$form.ShowDialog()

    if ($script:done -and -not $script:err) {
        try {
            $tmp = Join-Path $Root 'yeni'
            if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
            [IO.Compression.ZipFile]::ExtractToDirectory($zip, $tmp)
            if (Test-Path $App) { Remove-Item $App -Recurse -Force }
            Move-Item -Path $tmp -Destination $App
            Set-Content -Path $VerFile -Value $asset.updated_at
        } catch {
            [Windows.Forms.MessageBox]::Show('Güncelleme kurulamadı (oyun açık olabilir). Oyunu kapatıp kısayola tekrar tıkla.', 'Full Set') | Out-Null
        }
    }
    if (Test-Path $zip) { Remove-Item $zip -Force -ErrorAction SilentlyContinue }
    $exe = Find-Exe
}

if ($exe) {
    Start-Process -FilePath $exe.FullName -WorkingDirectory $exe.DirectoryName
} else {
    [Windows.Forms.MessageBox]::Show('Oyun indirilemedi. İnternet bağlantını kontrol edip kısayola tekrar tıkla.', 'Full Set') | Out-Null
}
