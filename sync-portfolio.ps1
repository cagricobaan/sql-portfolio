# Desktop\Talep\_portfolio_hazir klasorunu kontrol eder.
# Buraya elle (sadelestirilmis/sirket bilgisi icermeyen) birakilan .sql dosyalarini
# bu portfolio reposuna, dogal gorunumlu commit mesajlariyla ekler.
# Windows Task Scheduler ile her gun 17:05'te calisir.

$Source  = "C:\Users\ccoban\Desktop\Talep\_portfolio_hazir"
$Dest    = "C:\Users\ccoban\Documents\GitHub\sql-portfolio"
$LogFile = "C:\Users\ccoban\Documents\GitHub\sql-portfolio-sync.log"

$Messages = @(
    "{0} sorgusu eklendi",
    "{0} ustune calisma eklendi",
    "Yeni sorgu: {0}",
    "{0} icin ornek eklendi",
    "{0} sorgusunu portfolyoya ekledim"
)

function Write-Log($msg) {
    $line = "[{0}] {1}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $msg
    Add-Content -Path $LogFile -Value $line
}

Set-Location $Dest

try {
    if (-not (Test-Path $Source)) {
        Write-Log "Kaynak klasor bulunamadi: $Source"
        return
    }

    $files = Get-ChildItem -Path $Source -Recurse -File -ErrorAction Stop
    $addedAny = $false

    foreach ($file in $files) {
        $relative = $file.FullName.Substring($Source.Length).TrimStart('\')
        $destPath = Join-Path $Dest $relative
        $destDir = Split-Path $destPath -Parent
        if (-not (Test-Path $destDir)) {
            New-Item -ItemType Directory -Path $destDir -Force | Out-Null
        }

        $isNewOrChanged = $true
        if (Test-Path $destPath) {
            $srcHash = (Get-FileHash $file.FullName -Algorithm SHA256).Hash
            $dstHash = (Get-FileHash $destPath -Algorithm SHA256).Hash
            if ($srcHash -eq $dstHash) { $isNewOrChanged = $false }
        }

        if ($isNewOrChanged) {
            Copy-Item -Path $file.FullName -Destination $destPath -Force
            git add -- "$relative"
            $template = $Messages | Get-Random
            $commitMsg = $template -f $file.BaseName
            git commit -m "$commitMsg" | Out-Null
            Write-Log "Eklendi: $relative ($commitMsg)"
            $addedAny = $true
        }
    }

    if ($addedAny) {
        git push 2>>$LogFile
        Write-Log "Push tamamlandi."
    } else {
        Write-Log "Yeni dosya yok."
    }
} catch {
    Write-Log "HATA: $($_.Exception.Message)"
}
