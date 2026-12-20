<#
.SYNOPSIS
    Toont geinstalleerde drivers en zoekt driver-updates via Windows Update.
    Kan per update vragen of die geinstalleerd mag worden.

    STANDAARD draait het script in KIJKMODUS: er wordt niets geinstalleerd.
    Updaten gebeurt alleen met de optie -Update EN beheerdersrechten.
    Voor de eerste installatie maakt het script een back-up van de huidige
    (niet-Microsoft) drivers en probeert het een systeemherstelpunt te maken.

    LET OP: het script ziet alleen driver-updates die Windows Update aanbiedt.
    Drivers van bijvoorbeeld NVIDIA, BIOS en firmware komen op een Lenovo vaak
    via Lenovo Vantage / Lenovo System Update of de site van de fabrikant.

.PARAMETER Update
    Schakel updatemodus in: het script vraagt per driver-update om bevestiging.
    Werkt alleen als het script als beheerder draait.

.PARAMETER ExportList
    Schrijf de gevonden driver-UPDATES naar dit bestand (niet de geinstalleerde
    drivers; daarvoor is -ExportInstalled). Wordt genegeerd bij -ShowInstalled.
    Een update per regel: UpdateID;Titel;Fabrikant;Klasse;Datum;MB.
    Aan de bestandsnaam wordt automatisch _admin (met beheerdersrechten) of _user
    (zonder) toegevoegd: drivers.txt wordt drivers_admin.txt of drivers_user.txt.

.PARAMETER ImportList
    Gebruik dit bestand als filter: alleen updates op de lijst worden getoond en
    geinstalleerd. Per regel telt alleen het UpdateID (voor de eerste ;).
    Regels met # worden genegeerd.

.PARAMETER ShowInstalled
    Toon alle geinstalleerde drivers (naam, fabrikant, versie, datum, klasse)
    en stop daarna. Er wordt dan niet naar updates gezocht.

.PARAMETER ExportInstalled
    Schrijf de geinstalleerde drivers naar dit CSV-bestand en stop daarna.
    Ook hier wordt _admin of _user toegevoegd: geinstalleerd.csv wordt
    geinstalleerd_admin.csv of geinstalleerd_user.csv.

.PARAMETER IncludeMicrosoft
    Neem bij -ShowInstalled en -ExportInstalled ook drivers van Microsoft mee
    (standaard worden die weggelaten, omdat het er erg veel zijn).

.PARAMETER SkipBackup
    Sla de back-up van de drivers en het herstelpunt over (niet aangeraden).

.PARAMETER BackupPath
    Map waarin back-ups komen. Standaard: DriverBackups naast het script.
    Per run wordt een submap met datum en tijd gemaakt.

.PARAMETER LogPath
    Pad van het logbestand. Standaard: Update-Drivers.log naast het script.
    Ook hier wordt _admin of _user toegevoegd: Update-Drivers_admin.log of
    Update-Drivers_user.log.

.EXAMPLE
    .\Update-Drivers.ps1
    (kijkmodus: zoekt driver-updates, installeert niets)

.EXAMPLE
    .\Update-Drivers.ps1 -ShowInstalled
    (overzicht van geinstalleerde drivers)

.EXAMPLE
    .\Update-Drivers.ps1 -Update -ImportList .\drivers-to-update-admin.txt
    (updatemodus als beheerder, alleen updates uit de lijst)
#>
param(
    [switch]$Update,
    [string]$ExportList,
    [string]$ImportList,
    [switch]$ShowInstalled,
    [string]$ExportInstalled,
    [switch]$IncludeMicrosoft,
    [switch]$SkipBackup,
    [string]$BackupPath,
    [string]$LogPath
)

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

# --- Account: administrator of gewone gebruiker -----------------------------
# Dit wordt als eerste bepaald, omdat de bestandsnamen van het logboek en van de
# uitvoer (-ExportList en -ExportInstalled) er een achtervoegsel van krijgen:
#   _admin = het script draait met beheerdersrechten
#   _user  = het script draait zonder beheerdersrechten
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
           ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$AccountSuffix = if ($isAdmin) { "_admin" } else { "_user" }

function Add-AccountSuffix {
    # Zet het achtervoegsel voor de extensie: drivers.txt -> drivers_admin.txt
    # Staat het achtervoegsel er al, dan blijft de naam ongewijzigd.
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $Path }
    $naam = [System.IO.Path]::GetFileNameWithoutExtension($Path)
    if ($naam.EndsWith($AccountSuffix, [System.StringComparison]::OrdinalIgnoreCase)) { return $Path }
    $dir  = [System.IO.Path]::GetDirectoryName($Path)
    $ext  = [System.IO.Path]::GetExtension($Path)
    $nieuw = "$naam$AccountSuffix$ext"
    if ([string]::IsNullOrEmpty($dir)) { return $nieuw }
    return (Join-Path $dir $nieuw)
}

# --- Logboek ---------------------------------------------------------------
$scriptMap = if ($PSScriptRoot) { $PSScriptRoot } else { $env:USERPROFILE }
$logPathGegeven = -not [string]::IsNullOrWhiteSpace($LogPath)
if (-not $logPathGegeven) { $LogPath = Join-Path $scriptMap "Update-Drivers.log" }
$logPadOrigineel = $LogPath
$LogPath = Add-AccountSuffix $LogPath

function Write-Log {
    param(
        [string]$Message,
        [ValidateSet("INFO", "WARN", "FOUT", "OK")][string]$Level = "INFO",
        [ConsoleColor]$Color = [ConsoleColor]::Gray,
        [switch]$NoConsole
    )
    $stamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    try {
        Add-Content -Path $LogPath -Value "$stamp [$Level] $Message" -Encoding UTF8 -ErrorAction Stop
    } catch {
        Write-Host "Kan niet naar het logbestand schrijven: $LogPath" -ForegroundColor Red
    }
    if (-not $NoConsole) { Write-Host $Message -ForegroundColor $Color }
}

$ScriptNaam = if ($PSCommandPath) { Split-Path $PSCommandPath -Leaf } else { "Update-Drivers.ps1" }
$exportGegeven          = -not [string]::IsNullOrWhiteSpace($ExportList)
$importGegeven          = -not [string]::IsNullOrWhiteSpace($ImportList)
$exportInstalledGegeven = -not [string]::IsNullOrWhiteSpace($ExportInstalled)
$exportOrigineel          = $ExportList
$exportInstalledOrigineel = $ExportInstalled
if ($exportGegeven)          { $ExportList      = Add-AccountSuffix $ExportList }
if ($exportInstalledGegeven) { $ExportInstalled = Add-AccountSuffix $ExportInstalled }
$backupPadGegeven       = -not [string]::IsNullOrWhiteSpace($BackupPath)
if (-not $backupPadGegeven) { $BackupPath = Join-Path $scriptMap "DriverBackups" }

Write-Log "==================== Start Update-Drivers ====================" -NoConsole
Write-Log "Gebruiker: $env:USERNAME | Computer: $env:COMPUTERNAME | Beheerder: $isAdmin | Achtervoegsel bestanden: $AccountSuffix" -NoConsole
Write-Log "Opties: Update=$($Update.IsPresent) ExportList=$ExportList ImportList=$ImportList ShowInstalled=$($ShowInstalled.IsPresent) ExportInstalled=$ExportInstalled IncludeMicrosoft=$($IncludeMicrosoft.IsPresent) SkipBackup=$($SkipBackup.IsPresent) BackupPath=$BackupPath LogPath=$LogPath" -NoConsole

# --- Hulpfuncties ----------------------------------------------------------
function Write-NaamMeldingen {
    # Toont onder welk account het script draait en welke bestandsnamen het gebruikt.
    param([switch]$Overzicht)
    Write-Log "Draait als gebruiker: $env:USERDOMAIN\$env:USERNAME" -Color DarkGray
    Write-Log "Bestandsnamen: logboek en uitvoer krijgen het achtervoegsel '$AccountSuffix' (_admin = met beheerdersrechten, _user = zonder)." -Color DarkGray
    if (-not $Overzicht -and $exportGegeven -and ($ExportList -ne $exportOrigineel)) {
        Write-Log "Let op: het achtervoegsel '$AccountSuffix' is aan de bestandsnaam van de lijst toegevoegd (opgegeven: '$exportOrigineel'), zodat de uitvoer van het administrator- en het gebruikersaccount niet door elkaar loopt." -Level WARN -Color Yellow
    }
    if ($exportInstalledGegeven -and ($ExportInstalled -ne $exportInstalledOrigineel)) {
        Write-Log "Let op: het achtervoegsel '$AccountSuffix' is aan de bestandsnaam van het CSV-bestand toegevoegd (opgegeven: '$exportInstalledOrigineel')." -Level WARN -Color Yellow
    }
    if ($logPathGegeven -and ($LogPath -ne $logPadOrigineel)) {
        Write-Log "Let op: het achtervoegsel '$AccountSuffix' is aan de naam van het logbestand toegevoegd (opgegeven: '$logPadOrigineel')." -Level WARN -Color Yellow
    }
}

function Get-InstalledDrivers {
    $d = Get-CimInstance -ClassName Win32_PnPSignedDriver -ErrorAction Stop |
         Where-Object { $_.DeviceName }
    if (-not $IncludeMicrosoft) {
        $d = $d | Where-Object { $_.Manufacturer -notlike 'Microsoft*' }
    }
    $d | ForEach-Object {
        [pscustomobject]@{
            Apparaat  = $_.DeviceName
            Fabrikant = $_.Manufacturer
            Versie    = $_.DriverVersion
            Datum     = if ($_.DriverDate) { $_.DriverDate.ToString('yyyy-MM-dd') } else { "" }
            Klasse    = $_.DeviceClass
            Inf       = $_.InfName
        }
    } | Sort-Object Klasse, Apparaat
}

function Remove-Puntkomma([string]$tekst) {
    if ($null -eq $tekst) { return "" }
    return ($tekst -replace ';', ',').Trim()
}

function Invoke-DriverBackup {
    # Geeft $true als doorgaan veilig is, $false als er gestopt moet worden.
    if ($SkipBackup) {
        Write-Log "Back-up en herstelpunt overgeslagen (-SkipBackup)." -Level WARN -Color Yellow
        return $true
    }
    $doelmap = Join-Path $BackupPath (Get-Date -Format "yyyyMMdd_HHmmss")
    Write-Log "Back-up maken van de huidige drivers naar: $doelmap" -Color Cyan
    try {
        New-Item -ItemType Directory -Path $doelmap -Force -ErrorAction Stop | Out-Null
        $uitgevoerd = @(Export-WindowsDriver -Online -Destination $doelmap -ErrorAction Stop)
        Write-Log "Back-up klaar: $($uitgevoerd.Count) driver(s) geexporteerd (alleen drivers van derden, geen Microsoft-drivers)." -Level OK -Color Green
    } catch {
        Write-Log "Back-up mislukt: $($_.Exception.Message)" -Level FOUT -Color Red
        Write-Log "Er wordt niets geinstalleerd. Los het probleem op, of start opnieuw met -SkipBackup als je zonder back-up wilt doorgaan." -Level FOUT -Color Red
        return $false
    }
    Write-Log "Systeemherstelpunt maken..." -Color Cyan
    try {
        Checkpoint-Computer -Description "Voor Update-Drivers" -RestorePointType MODIFY_SETTINGS -ErrorAction Stop
        Write-Log "Herstelpunt gemaakt." -Level OK -Color Green
    } catch {
        Write-Log "Geen herstelpunt gemaakt (Systeembeveiliging staat mogelijk uit, of er is in de afgelopen 24 uur al een gemaakt): $($_.Exception.Message)" -Level WARN -Color Yellow
    }
    return $true
}

# --- Alleen overzicht van geinstalleerde drivers ----------------------------
if ($ShowInstalled.IsPresent -or $exportInstalledGegeven) {
    Write-Host ""
    Write-Log "MODUS: OVERZICHT van geinstalleerde drivers (er wordt niet naar updates gezocht en niets aangepast)." -Color Cyan
    Write-NaamMeldingen -Overzicht
    if (-not $IncludeMicrosoft) {
        Write-Log "Drivers van Microsoft worden weggelaten. Gebruik -IncludeMicrosoft om ze ook te zien." -Color DarkGray
    }
    if ($exportGegeven -or $importGegeven -or $Update.IsPresent) {
        Write-Log "LET OP: -ExportList, -ImportList en -Update horen bij het zoeken naar driver-updates en worden in overzichtmodus GENEGEERD. Er is dus geen lijst met updates gemaakt." -Level WARN -Color Yellow
        if ($exportGegeven) {
            Write-Log "Wil je de geinstalleerde drivers in een bestand? Gebruik -ExportInstalled .\geinstalleerd.csv" -Level WARN -Color Yellow
        }
    }
    try {
        $geinstalleerd = @(Get-InstalledDrivers)
    } catch {
        Write-Log "Kon de geinstalleerde drivers niet ophalen: $($_.Exception.Message)" -Level FOUT -Color Red
        exit 1
    }
    Write-Log "$($geinstalleerd.Count) driver(s) gevonden." -Color Cyan
    foreach ($g in $geinstalleerd) {
        Write-Log "  $($g.Klasse) | $($g.Apparaat) | $($g.Fabrikant) | $($g.Versie) | $($g.Datum)" -NoConsole
    }
    if ($ShowInstalled.IsPresent) {
        $geinstalleerd | Format-Table Klasse, Apparaat, Fabrikant, Versie, Datum -AutoSize | Out-String -Width 250 | Write-Host
    }
    if ($ShowInstalled.IsPresent -and -not $exportInstalledGegeven) {
        Write-Log "Wil je deze lijst opslaan? Voeg -ExportInstalled .\geinstalleerd.csv toe." -Color DarkGray
    }
    if ($exportInstalledGegeven) {
        try {
            $geinstalleerd | Export-Csv -LiteralPath $ExportInstalled -Delimiter ';' -NoTypeInformation -Encoding UTF8 -ErrorAction Stop
            Write-Log "Lijst opgeslagen in: $((Resolve-Path -LiteralPath $ExportInstalled).Path)" -Level OK -Color Green
        } catch {
            Write-Log "Kon de lijst niet opslaan in '$ExportInstalled': $($_.Exception.Message)" -Level FOUT -Color Red
        }
    }
    Write-Log "==================== Einde (overzicht) ====================" -NoConsole
    exit 0
}

# --- Invoerlijst inlezen en controleren (voordat er iets gebeurt) ----------
$lijstIds = @()
if ($importGegeven) {
    if (-not (Test-Path -LiteralPath $ImportList -PathType Leaf)) {
        Write-Log "De lijst om te importeren bestaat niet: $ImportList" -Level FOUT -Color Red
        exit 1
    }
    $lijstIds = @(
        Get-Content -LiteralPath $ImportList -Encoding UTF8 |
            ForEach-Object { $_.Trim() } |
            Where-Object { $_ -and -not $_.StartsWith("#") } |
            ForEach-Object { ($_ -split ';')[0].Trim() } |
            Where-Object { $_ }
    )
    if ($lijstIds.Count -eq 0) {
        Write-Log "De lijst bevat geen updates (lege regels en regels met # tellen niet mee): $ImportList" -Level FOUT -Color Red
        exit 1
    }
}

# Updaten mag alleen met -Update EN beheerdersrechten. Anders: kijkmodus.
$updateMode = ($Update.IsPresent -and $isAdmin)

# --- Melding: in welke modus start het script? ----------------------------
Write-Host ""
Write-Host "============================================================" -ForegroundColor DarkGray
if ($isAdmin) {
    Write-Log "Beheerdersrechten: JA" -Level INFO -Color Green
} else {
    Write-Log "Beheerdersrechten: NEE" -Level WARN -Color Yellow
}
Write-NaamMeldingen

if ($updateMode) {
    Write-Log "MODUS: UPDATE" -Color Cyan
    Write-Log "Het script start met beheerdersrechten en de optie -Update is opgegeven." -Color Gray
    Write-Log "Wat er gaat gebeuren: het script toont eerst alle beschikbare driver-updates en vraagt daarna per update of die geinstalleerd mag worden (Ja / Nee / Alles hierna / Stoppen)." -Color Gray
    if ($SkipBackup) {
        Write-Log "LET OP: -SkipBackup is opgegeven. Er wordt GEEN back-up van de drivers en GEEN herstelpunt gemaakt." -Level WARN -Color Yellow
    } else {
        Write-Log "Voor de eerste installatie maakt het script een back-up van de huidige drivers in '$BackupPath' en probeert het een systeemherstelpunt te maken. Mislukt de back-up, dan wordt niets geinstalleerd." -Color Gray
    }
    Write-Log "Sommige driver-updates vragen om een herstart. Dat wordt aan het eind gemeld." -Color Gray
}
elseif ($isAdmin -and -not $Update.IsPresent) {
    Write-Log "MODUS: KIJKEN (standaard)" -Level WARN -Color Yellow
    Write-Log "Het script start met beheerdersrechten, maar de optie -Update is niet opgegeven." -Color Gray
    Write-Log "Wat er gaat gebeuren: het script toont alleen welke driver-updates beschikbaar zijn. Er wordt niets geinstalleerd." -Color Gray
    Write-Log "Wil je wel updaten? Start het script opnieuw met: .\$ScriptNaam -Update" -Color Gray
}
elseif (-not $isAdmin -and $Update.IsPresent) {
    Write-Log "MODUS: KIJKEN (updaten niet mogelijk)" -Level WARN -Color Yellow
    Write-Log "De optie -Update is opgegeven, maar het script start zonder beheerdersrechten." -Color Gray
    Write-Log "Wat er gaat gebeuren: het script toont alleen welke driver-updates beschikbaar zijn. Er wordt niets geinstalleerd." -Color Gray
    Write-Log "Start Windows PowerShell als beheerder (rechtermuisklik op Start > Terminal (beheerder)) en voer het script daar opnieuw uit met -Update." -Color Gray
}
else {
    Write-Log "MODUS: KIJKEN (standaard)" -Level WARN -Color Yellow
    Write-Log "Het script start zonder beheerdersrechten en zonder de optie -Update." -Color Gray
    Write-Log "Wat er gaat gebeuren: het script toont alleen welke driver-updates beschikbaar zijn. Er wordt niets geinstalleerd." -Color Gray
    Write-Log "Wil je updaten? Start Windows PowerShell als beheerder en voer uit: .\$ScriptNaam -Update" -Color Gray
}

if ($importGegeven) {
    Write-Log "FILTER: alleen de $($lijstIds.Count) update(s) uit de lijst '$ImportList' worden getoond en geinstalleerd. Alle andere worden genegeerd." -Color Cyan
}
if ($exportGegeven) {
    Write-Log "EXPORT: de gevonden driver-updates worden opgeslagen in '$ExportList'." -Color Cyan
}
Write-Host "============================================================" -ForegroundColor DarkGray

# --- Info over opties die niet zijn meegegeven ----------------------------
$opties = @(
    @{ Naam = "Update"; Gegeven = $Update.IsPresent
       Tekst = "Installeert driver-updates, met per update een vraag om bevestiging. Werkt alleen als beheerder. Zonder deze optie blijft het script in kijkmodus." },
    @{ Naam = "ExportList"; Gegeven = $exportGegeven
       Tekst = "Slaat de gevonden driver-updates op in een tekstbestand, bijvoorbeeld -ExportList .\drivers.txt (het bestand wordt dan drivers_admin.txt of drivers_user.txt). Die lijst kun je aanpassen en gebruiken met -ImportList." },
    @{ Naam = "ImportList"; Gegeven = $importGegeven
       Tekst = "Gebruikt een lijst als filter, bijvoorbeeld -ImportList .\drivers-to-update-admin.txt. Alleen updates op die lijst worden getoond en geinstalleerd." },
    @{ Naam = "ShowInstalled"; Gegeven = $false
       Tekst = "Toont alle geinstalleerde drivers en stopt daarna (zoekt niet naar updates). Handig om te zien wat er draait en hoe oud het is." },
    @{ Naam = "ExportInstalled"; Gegeven = $false
       Tekst = "Slaat de geinstalleerde drivers op in een CSV-bestand, bijvoorbeeld -ExportInstalled .\geinstalleerd.csv (het bestand wordt dan geinstalleerd_admin.csv of geinstalleerd_user.csv), en stopt daarna." },
    @{ Naam = "SkipBackup"; Gegeven = $SkipBackup.IsPresent
       Tekst = "Slaat de back-up en het herstelpunt over. Niet aangeraden. Zonder deze optie wordt er voor de eerste installatie een back-up gemaakt." },
    @{ Naam = "BackupPath"; Gegeven = $backupPadGegeven
       Tekst = "Kies zelf waar de back-ups komen. Nu: $BackupPath" },
    @{ Naam = "LogPath"; Gegeven = $logPathGegeven
       Tekst = "Kies zelf waar het logbestand komt, bijvoorbeeld -LogPath D:\Logs\drivers.log. Er wordt automatisch _admin of _user aan de naam toegevoegd. Nu: $LogPath" }
)
$nietGegeven = @($opties | Where-Object { -not $_.Gegeven })
if ($nietGegeven.Count -gt 0) {
    Write-Host ""
    Write-Log "Opties die je niet hebt meegegeven:" -Color Cyan
    foreach ($o in $nietGegeven) {
        Write-Log ("  -{0,-16} {1}" -f $o.Naam, $o.Tekst) -Color Gray
    }
    Write-Log "Voorbeeld: .\$ScriptNaam -Update -ImportList .\drivers-to-update-admin.txt" -Color DarkGray
}
Write-Host ""
Write-Host "Logbestand: $LogPath" -ForegroundColor DarkGray
Write-Host ""

# --- Driver-updates zoeken via Windows Update -------------------------------
Write-Log "Zoeken naar driver-updates via Windows Update (dit kan een minuut duren)..." -Color Cyan
try {
    $sessie = New-Object -ComObject Microsoft.Update.Session
    $sessie.ClientApplicationID = "Update-Drivers"
    $zoeker = $sessie.CreateUpdateSearcher()
    $zoekResultaat = $zoeker.Search("IsInstalled=0 and Type='Driver' and IsHidden=0")
} catch {
    Write-Log "Zoeken via Windows Update is mislukt: $($_.Exception.Message)" -Level FOUT -Color Red
    Write-Log "Controleer je internetverbinding en of de service 'Windows Update' niet is uitgeschakeld." -Level FOUT -Color Red
    exit 1
}

$alleDrivers = @()
for ($i = 0; $i -lt $zoekResultaat.Updates.Count; $i++) {
    $u = $zoekResultaat.Updates.Item($i)
    $datum = ""
    try { $datum = $u.DriverVerDate.ToString('yyyy-MM-dd') } catch { }
    $herstart = $false
    try { $herstart = ($u.InstallationBehavior.RebootBehavior -ne 0) } catch { }
    $alleDrivers += [pscustomobject]@{
        Id        = "$($u.Identity.UpdateID)"
        Titel     = Remove-Puntkomma $u.Title
        Fabrikant = Remove-Puntkomma $u.DriverManufacturer
        Klasse    = Remove-Puntkomma $u.DriverClass
        Datum     = $datum
        MB        = [math]::Round([double]$u.MaxDownloadSize / 1MB, 1)
        Herstart  = $herstart
        Obj       = $u
    }
}

if ($alleDrivers.Count -eq 0) {
    Write-Log "Geen driver-updates gevonden via Windows Update." -Level OK -Color Green
    Write-Log "Let op: drivers van o.a. NVIDIA, BIOS en firmware komen op een Lenovo vaak via Lenovo Vantage of Lenovo System Update." -Color DarkGray
    if ($exportGegeven) { Write-Log "Er is geen lijst gemaakt omdat er geen updates zijn." -Level WARN -Color Yellow }
    Write-Log "==================== Einde ====================" -NoConsole
    exit 0
}

# --- Filteren met de invoerlijst -------------------------------------------
$drivers = $alleDrivers
if ($importGegeven) {
    $drivers = @($alleDrivers | Where-Object { $lijstIds -contains $_.Id })

    foreach ($a in @($alleDrivers | Where-Object { $lijstIds -notcontains $_.Id })) {
        Write-Log "Niet op de lijst, genegeerd: $($a.Titel) [$($a.Id)]" -NoConsole
    }
    $gevondenIds = @($alleDrivers | ForEach-Object { $_.Id })
    $nietBeschikbaar = @($lijstIds | Where-Object { $gevondenIds -notcontains $_ })
    if ($nietBeschikbaar.Count -gt 0) {
        Write-Log "Op de lijst, maar nu niet beschikbaar via Windows Update (al geinstalleerd, vervangen of ingetrokken):" -Level INFO -Color DarkGray
        foreach ($z in $nietBeschikbaar) { Write-Log "  - $z" -Color DarkGray }
        Write-Host ""
    }
    Write-Log "$($alleDrivers.Count) driver-update(s) gevonden, waarvan $($drivers.Count) op de lijst." -Color Cyan
}

# --- Lijst exporteren ------------------------------------------------------
if ($exportGegeven) {
    if ($drivers.Count -eq 0) {
        Write-Log "Er is geen lijst gemaakt: er zijn geen updates om te exporteren." -Level WARN -Color Yellow
    } else {
        $uitvoer = @(
            "# Update-Drivers lijst - gemaakt op $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')",
            "# Gemaakt als: $env:USERDOMAIN\$env:USERNAME (type: $($AccountSuffix.TrimStart('_')))",
            "# Formaat per regel: UpdateID;Titel;Fabrikant;Klasse;Datum;Grootte in MB",
            "# Verwijder een regel, of zet er een # voor, om die update NIET te installeren.",
            "# Gebruik de lijst daarna met: .\$ScriptNaam -Update -ImportList `"$ExportList`""
        )
        foreach ($a in $drivers) {
            $uitvoer += "$($a.Id);$($a.Titel);$($a.Fabrikant);$($a.Klasse);$($a.Datum);$($a.MB)"
        }
        try {
            Set-Content -LiteralPath $ExportList -Value $uitvoer -Encoding UTF8 -ErrorAction Stop
            $volledig = (Resolve-Path -LiteralPath $ExportList).Path
            Write-Log "Lijst met $($drivers.Count) update(s) opgeslagen in: $volledig" -Level OK -Color Green
        } catch {
            Write-Log "Kon de lijst niet opslaan in '$ExportList': $($_.Exception.Message)" -Level FOUT -Color Red
        }
    }
}

# --- Overzicht -------------------------------------------------------------
if ($drivers.Count -eq 0) {
    Write-Log "Geen van de updates op de lijst is beschikbaar." -Level OK -Color Green
    Write-Log "==================== Einde ====================" -NoConsole
    exit 0
}

Write-Host ""
Write-Log "$($drivers.Count) driver-update(s) kunnen worden geinstalleerd:" -Color Cyan
foreach ($a in $drivers) {
    Write-Log "  - $($a.Titel) [$($a.Id)] | $($a.Fabrikant) | $($a.Klasse) | $($a.Datum) | $($a.MB) MB" -NoConsole
}
$drivers | Format-Table Titel, Fabrikant, Klasse, Datum, MB -AutoSize -Wrap | Out-String -Width 250 | Write-Host

if (-not $updateMode) {
    Write-Log "Kijkmodus: er is niets geinstalleerd." -Level WARN -Color Yellow
    if ($isAdmin) {
        Write-Log "Wil je deze updates installeren? Start opnieuw met: .\$ScriptNaam -Update" -Color Gray
    } else {
        Write-Log "Wil je deze updates installeren? Start Windows PowerShell als beheerder en voer uit: .\$ScriptNaam -Update" -Color Gray
    }
    if (-not $exportGegeven -and -not $importGegeven) {
        Write-Log "Alleen bepaalde updates installeren? Maak eerst een lijst met -ExportList .\drivers.txt (het bestand heet dan drivers${AccountSuffix}.txt), zet de gewenste updates in een eigen lijst en gebruik die met -ImportList .\drivers-to-update-admin.txt" -Color Gray
    }
    Write-Log "==================== Einde (kijkmodus) ====================" -NoConsole
    exit 0
}

# --- Per update vragen (alleen in updatemodus) -----------------------------
$alles = $false
$gelukt = 0; $mislukt = 0; $overgeslagen = 0
$teller = 0
$gestopt = $false
$backupGedaan = $false
$herstartNodig = $false

foreach ($app in $drivers) {
    $teller++
    $doen = $alles

    if (-not $alles) {
        Write-Host "[$teller/$($drivers.Count)] $($app.Titel)" -ForegroundColor Yellow
        $extra = "    Fabrikant: $($app.Fabrikant) | Klasse: $($app.Klasse) | Datum: $($app.Datum) | $($app.MB) MB"
        if ($app.Herstart) { $extra += " | kan een herstart vragen" }
        Write-Host $extra -ForegroundColor DarkGray
        while ($true) {
            $antwoord = (Read-Host "Installeren? [J]a / [N]ee / [A]lles hierna / [S]toppen").Trim().ToLower()
            if ($antwoord -in @("j", "ja", "y", "yes"))   { $doen = $true;  break }
            if ($antwoord -in @("n", "nee", "no"))        { $doen = $false; break }
            if ($antwoord -in @("a", "alles", "all"))     { $doen = $true; $alles = $true; break }
            if ($antwoord -in @("s", "stop", "stoppen"))  { $gestopt = $true; break }
            Write-Host "Kies J, N, A of S." -ForegroundColor DarkGray
        }
        if ($gestopt) { Write-Log "Gestopt door gebruiker." -Level WARN -Color Yellow; break }
    }

    if ($doen) {
        # Back-up en herstelpunt: een keer, vlak voor de eerste installatie
        if (-not $backupGedaan) {
            $backupOk = Invoke-DriverBackup
            $backupGedaan = $true
            if (-not $backupOk) { $gestopt = $true; break }
        }

        Write-Log "Installeren: $($app.Titel) [$($app.Id)]" -Color Cyan
        try {
            if (-not $app.Obj.EulaAccepted) { $app.Obj.AcceptEula() }

            $collectie = New-Object -ComObject Microsoft.Update.UpdateColl
            [void]$collectie.Add($app.Obj)

            Write-Log "  Downloaden..." -Color Gray
            $downloader = $sessie.CreateUpdateDownloader()
            $downloader.Updates = $collectie
            $dlResultaat = $downloader.Download()
            if ($dlResultaat.ResultCode -ne 2) {
                throw ("Download mislukt (resultaatcode {0}, HRESULT 0x{1:X8})" -f $dlResultaat.ResultCode, $dlResultaat.HResult)
            }

            Write-Log "  Installeren..." -Color Gray
            $installer = $sessie.CreateUpdateInstaller()
            $installer.Updates = $collectie
            $res = $installer.Install()

            # ResultCode: 2 = gelukt, 3 = gelukt met fouten, 4 = mislukt, 5 = afgebroken
            if ($res.ResultCode -eq 2) {
                $gelukt++
                Write-Log "Gelukt: $($app.Titel)" -Level OK -Color Green
            } elseif ($res.ResultCode -eq 3) {
                $gelukt++
                Write-Log "Gelukt, maar met waarschuwingen: $($app.Titel) (HRESULT 0x$('{0:X8}' -f $res.HResult))" -Level WARN -Color Yellow
            } else {
                $mislukt++
                Write-Log ("Mislukt: {0} (resultaatcode {1}, HRESULT 0x{2:X8})" -f $app.Titel, $res.ResultCode, $res.HResult) -Level FOUT -Color Red
            }
            if ($res.RebootRequired) {
                $herstartNodig = $true
                Write-Log "  Voor deze update is een herstart nodig." -Level WARN -Color Yellow
            }
        } catch {
            $mislukt++
            Write-Log "Mislukt: $($app.Titel): $($_.Exception.Message)" -Level FOUT -Color Red
        }
        Write-Host ""
    } else {
        $overgeslagen++
        Write-Log "Overgeslagen: $($app.Titel)" -NoConsole
    }
}

# --- Samenvatting ----------------------------------------------------------
Write-Host "----------------------------------------"
Write-Log "Klaar. Gelukt: $gelukt | Mislukt: $mislukt | Overgeslagen: $overgeslagen" -Color White
if ($herstartNodig) {
    Write-Log "HERSTART NODIG: start je computer opnieuw op om de driver-updates af te ronden." -Level WARN -Color Yellow
}
if ($backupGedaan -and -not $SkipBackup) {
    Write-Log "Back-ups van de vorige drivers staan in: $BackupPath" -Color Gray
}
Write-Log "==================== Einde ====================" -NoConsole
Write-Host "Logbestand: $LogPath" -ForegroundColor DarkGray
