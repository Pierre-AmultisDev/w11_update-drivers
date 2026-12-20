# Update-Apps en Update-Drivers

Twee PowerShell-scripts (met .cmd-starters) voor Windows:

- **`Update-Apps.ps1`** werkt applicaties bij via winget.
- **`Update-Drivers.ps1`** toont geïnstalleerde drivers en werkt drivers bij via Windows Update (zie [Drivers](#drivers)).

Beide draaien standaard in kijkmodus en werken met dezelfde opzet: lijsten, logboek en meldingen.

## Update-Apps

Een PowerShell-script (met een .cmd-starter) dat met **winget** laat zien welke Windows-applicaties een update hebben en je **per app** laat kiezen of die bijgewerkt wordt. Je kunt de gevonden updates exporteren naar een lijst, die lijst aanpassen en daarna alleen de apps op die lijst bijwerken.

## Kenmerken

- **Standaard kijkmodus**: zonder extra opties wordt er niets geïnstalleerd.
- **Beheerderscontrole**: updaten werkt alleen met `-Update` én beheerdersrechten. Bij elke start meldt het script duidelijk in welke modus het draait en waarom.
- **Per app bevestigen**: Ja / Nee / Alles hierna / Stoppen.
- **Lijsten**: exporteer de gevonden updates (`-ExportList`) en gebruik een lijst als filter (`-ImportList`).
- **Logboek** met datum en tijd, inclusief de uitvoer van winget.
- Uitleg over de opties die je niet hebt meegegeven.

## Vereisten

- Windows 10 (1809 of nieuwer) of Windows 11
- [winget](https://learn.microsoft.com/windows/package-manager/winget/) (onderdeel van "App Installer"). Controleer met `winget --version`.
- Windows PowerShell 5.1 of nieuwer (standaard aanwezig)
- Beheerdersrechten, alleen om updates te installeren

## Bestanden in deze repository

| Bestand | Doel |
|---|---|
| `Update-Apps.ps1` | Het hoofdscript |
| `Update-Apps-from_list.cmd` | Start het script in updatemodus met je lijst (`apps-to-update.txt`). Werkt ook als administrator, in de map waar het bestand staat |
| `apps.txt.TEMPLATE` | Uitleg en voorbeeld van de lijst die `-ExportList` maakt |
| `apps-to-update.txt.TEMPLATE` | Uitleg en voorbeeld van jouw lijst met apps die bijgewerkt mogen worden |
| `Update-Drivers.ps1` | Script voor drivers: overzicht en updates via Windows Update |
| `Update-Drivers-from_list.cmd` | Start `Update-Drivers.ps1` in updatemodus met `drivers-to-update.txt` |
| `drivers.txt.TEMPLATE` | Uitleg en voorbeeld van de lijst die `-ExportList` maakt (drivers) |
| `drivers-to-update.txt.TEMPLATE` | Uitleg en voorbeeld van jouw lijst met driver-updates |
| `.gitignore` | Houdt je persoonlijke `.txt`-lijsten en logbestanden uit Git |
| `LICENSE` | MIT-licentie |

## Snel starten

1. Download of clone de repository naar een map waar je schrijfrechten hebt (dus niet `C:\Program Files`).
2. Kijk welke updates er zijn (kijkmodus, installeert niets):

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Update-Apps.ps1
   ```

3. Wil je updaten? Start PowerShell **als beheerder** (rechtermuisklik op Start, dan *Terminal (beheerder)*), ga naar de map en voer uit:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Update-Apps.ps1 -Update
   ```

`-ExecutionPolicy Bypass` geldt alleen voor die ene run. Je hoeft geen systeeminstelling te wijzigen.

## Modi

| Beheerder | `-Update` | Modus | Wat er gebeurt |
|---|---|---|---|
| Ja | Ja | **Update** | Toont de updates en vraagt per app om bevestiging |
| Ja | Nee | Kijken | Toont alleen de updates (standaard) |
| Nee | Ja | Kijken | Updaten is niet mogelijk, het script legt uit hoe je als beheerder start |
| Nee | Nee | Kijken | Toont alleen de updates (standaard) |

## Opties

| Optie | Uitleg |
|---|---|
| `-Update` | Schakelt updatemodus in. Werkt alleen als beheerder |
| `-ExportList <pad>` | Schrijft de gevonden updates naar een tekstbestand |
| `-ImportList <pad>` | Gebruikt een lijst als filter: alleen apps op de lijst worden getoond en bijgewerkt |
| `-IncludeUnknown` | Toont ook apps waarvan winget de huidige versie niet kent |
| `-LogPath <pad>` | Kies zelf waar het logbestand komt (standaard `Update-Apps.log` naast het script) |

Opties kun je combineren:

```powershell
.\Update-Apps.ps1 -Update -ImportList .\apps-to-update.txt -IncludeUnknown -LogPath D:\Logs\updates.log
```

## Werken met lijsten

Zo update je alleen de apps die je zelf kiest:

1. **Exporteer** de gevonden updates (kijkmodus):

   ```powershell
   .\Update-Apps.ps1 -ExportList .\apps.txt
   ```

2. **Maak je eigen lijst.** Kopieer `apps-to-update.txt.TEMPLATE` naar `apps-to-update.txt` en zet daarin de regels uit `apps.txt` van de apps die je wilt bijwerken.
3. **Update alleen die apps** (als beheerder):

   ```powershell
   .\Update-Apps.ps1 -Update -ImportList .\apps-to-update.txt
   ```

   Of dubbelklik op `Update-Apps-from_list.cmd` (zie hieronder).

### Formaat van een lijst

Een app per regel:

```
Id;Naam;Huidige versie;Nieuwe versie
```

Alleen het **Id** (het deel voor de eerste `;`) telt, dus een regel met alleen `Mozilla.Firefox` werkt ook. Regels die met `#` beginnen en lege regels worden genegeerd. Een Id vind je met `winget list` of `winget search <naam>`. Meer uitleg staat in de `.TEMPLATE`-bestanden.

Apps op de lijst zonder beschikbare update worden overgeslagen en in het log vermeld. Een lijst die ontbreekt of leeg is geeft een foutmelding voordat er iets gebeurt.

## Het .cmd-bestand

`Update-Apps-from_list.cmd` start het script in updatemodus met `apps-to-update.txt`. Klik met rechts op het bestand en kies **Als administrator uitvoeren**.

Het bestand gaat zelf naar de map waar het staat (ook als Windows het start in `C:\Windows\System32`), dus `Update-Apps.ps1` en `apps-to-update.txt` moeten in dezelfde map staan.

## Logboek

Standaard schrijft het script naar `Update-Apps.log` in de map van het script. Bij elke run komt er bij:

- de gebruiker, computer en de gekozen opties
- of er beheerdersrechten waren en in welke modus het draaide
- de gevonden updates (oude en nieuwe versie)
- per update of die is gelukt of mislukt, met de uitvoer van winget en de exitcode
- overgeslagen apps en een eventuele stop door de gebruiker

## Veelvoorkomende problemen

| Probleem | Oplossing |
|---|---|
| "Het uitvoeren van scripts is uitgeschakeld" | Start het script met `-ExecutionPolicy Bypass` (zie Snel starten) of via het .cmd-bestand. Heb je het gedownload, probeer dan eerst `Unblock-File .\Update-Apps.ps1` |
| "winget is niet gevonden" | Installeer of update *App Installer* via de Microsoft Store |
| Een update mislukt | Sluit de app als die open staat en probeer opnieuw. In het log staat de uitvoer van winget en de exitcode. Handmatig proberen kan met `winget upgrade --id <Id>` |
| Een app staat niet in de lijst | Hij is niet via winget geïnstalleerd of winget kent de versie niet. Probeer `-IncludeUnknown` |
| "Kon de kolommen van winget niet herkennen" | De uitvoer van winget is anders dan verwacht. Open een issue en voeg de uitvoer van `winget upgrade` toe |

## Let op

- Het script installeert updates met `--silent` en accepteert daarbij automatisch de **pakket- en bronovereenkomsten** van winget. Lees die zo nodig vooraf met `winget show <Id>`.
- De uitvoer van `winget upgrade` wordt gelezen op basis van kolomposities. Als winget de opmaak verandert, kan dat de herkenning beïnvloeden.
- Gebruik op eigen risico en controleer de lijst voordat je bevestigt.

## Privacy en Git

Je eigen lijsten (`apps.txt`, `apps-to-update.txt`) en het logbestand bevatten welke software je hebt geïnstalleerd. Het meegeleverde `.gitignore` sluit daarom alle `.txt`-, `.csv`- en `.log`-bestanden uit, en ook de map `DriverBackups`. De `.TEMPLATE`-bestanden worden wel meegenomen.

## Drivers

`Update-Drivers.ps1` heeft dezelfde opzet als `Update-Apps.ps1`: standaard kijkmodus, `-Update` alleen met beheerdersrechten, lijsten om te exporteren en te filteren, een logboek en meldingen bij de start. Gebruik **Windows PowerShell** (`powershell.exe`), niet PowerShell 7.

### Wat het script wel en niet kan

- Het zoekt driver-updates via de **Windows Update-API**. Het ziet dus alleen wat Microsoft aanbiedt.
- Drivers van bijvoorbeeld NVIDIA, en BIOS en firmware, komen vaak via de fabrikant (bij Lenovo: Lenovo Vantage of Lenovo System Update). Die ziet het script niet. BIOS en firmware kun je het beste niet automatiseren.

### Geïnstalleerde drivers bekijken of exporteren

```powershell
# Overzicht in de terminal (zonder Microsoft-drivers)
.\Update-Drivers.ps1 -ShowInstalled

# Naar een CSV-bestand (bijvoorbeeld voor Excel), inclusief Microsoft-drivers
.\Update-Drivers.ps1 -ExportInstalled .\geinstalleerd.csv -IncludeMicrosoft
```

Deze opties tonen of exporteren alleen en stoppen daarna. Er wordt dan niet naar updates gezocht. `-ExportList`, `-ImportList` en `-Update` worden in die modus genegeerd: `-ExportList` is voor de lijst met *updates*, `-ExportInstalled` voor de lijst met *geïnstalleerde drivers*.

### Driver-updates zoeken en installeren

```powershell
# Kijkmodus (installeert niets)
powershell -ExecutionPolicy Bypass -File .\Update-Drivers.ps1

# Lijst maken, aanpassen en alleen die updates installeren (als beheerder)
.\Update-Drivers.ps1 -ExportList .\drivers.txt
.\Update-Drivers.ps1 -Update -ImportList .\drivers-to-update.txt
```

Een lijst heeft het formaat `UpdateID;Titel;Fabrikant;Klasse;Datum;MB`. Het UpdateID is een lange code (GUID), dus kopieer regels uit een door het script gemaakte lijst in plaats van ze te typen. Zie `drivers-to-update.txt.TEMPLATE`. Je kunt ook `Update-Drivers-from_list.cmd` als administrator uitvoeren.

### Back-up en herstelpunt

Voordat de eerste driver wordt geïnstalleerd maakt het script:

1. een **back-up van de huidige drivers van derden** met `Export-WindowsDriver`, in `DriverBackups\<datum-tijd>` naast het script (kan enkele honderden MB tot meer dan 1 GB zijn);
2. een **systeemherstelpunt**. Dit lukt alleen als Systeembeveiliging aan staat en er de afgelopen 24 uur niet al een herstelpunt is gemaakt. Dat is een waarschuwing, geen fout.

Mislukt de back-up, dan wordt er niets geïnstalleerd. Met `-SkipBackup` sla je beide over (niet aangeraden). Met `-BackupPath` kies je een andere map.

### Opties van Update-Drivers

| Optie | Uitleg |
|---|---|
| `-Update` | Schakelt updatemodus in. Werkt alleen als beheerder |
| `-ExportList <pad>` | Schrijft de gevonden driver-updates naar een tekstbestand |
| `-ImportList <pad>` | Alleen updates op de lijst worden getoond en geïnstalleerd |
| `-ShowInstalled` | Toont geïnstalleerde drivers en stopt |
| `-ExportInstalled <pad>` | Schrijft geïnstalleerde drivers naar een CSV-bestand en stopt |
| `-IncludeMicrosoft` | Neemt bij de twee opties hierboven ook Microsoft-drivers mee |
| `-SkipBackup` | Slaat back-up en herstelpunt over |
| `-BackupPath <pad>` | Map voor de back-ups (standaard `DriverBackups` naast het script) |
| `-LogPath <pad>` | Logbestand (standaard `Update-Drivers.log` naast het script) |

### Let op bij drivers

- Een verkeerde driver kan het systeem onstabiel maken. Draai het script eerst in kijkmodus en wees voorzichtig met video-, netwerk- en chipsetdrivers.
- Sommige updates vragen om een herstart. Het script meldt dat aan het eind, maar herstart zelf niet.
- Het script accepteert automatisch de licentievoorwaarden (EULA) van de update die je bevestigt.
- Terugzetten van een driver kan via Apparaatbeheer (*Vorige stuurprogramma*), via het herstelpunt, of met de back-up: kies in Apparaatbeheer *Stuurprogramma bijwerken > Op mijn computer zoeken* en wijs de map met de back-up aan.

## Licentie

Dit project valt onder de [MIT-licentie](LICENSE).
