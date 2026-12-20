# Update-Drivers

Een PowerShell-script (met een .cmd-starter) dat **geïnstalleerde drivers** toont en **driver-updates** zoekt via Windows Update. Je kiest **per update** of die geïnstalleerd wordt. Je kunt de gevonden updates exporteren naar een lijst, die lijst aanpassen en daarna alleen de updates op die lijst installeren.

## Kenmerken

- **Standaard kijkmodus**: zonder extra opties wordt er niets geïnstalleerd.
- **Beheerderscontrole**: installeren werkt alleen met `-Update` én beheerdersrechten. Bij elke start meldt het script duidelijk in welke modus het draait en waarom.
- **Per update bevestigen**: Ja / Nee / Alles hierna / Stoppen.
- **Back-up vooraf**: voor de eerste installatie worden de huidige drivers geëxporteerd en wordt een systeemherstelpunt gemaakt.
- **Overzicht van geïnstalleerde drivers**, op het scherm of als CSV-bestand.
- **Lijsten**: exporteer de gevonden updates (`-ExportList`) en gebruik een lijst als filter (`-ImportList`).
- **Logboek** met datum en tijd.
- Uitleg over de opties die je niet hebt meegegeven.

## Wat het script wel en niet kan

- Het zoekt driver-updates via de **Windows Update-API**. Het ziet dus alleen wat Microsoft aanbiedt.
- Drivers van bijvoorbeeld NVIDIA, en BIOS en firmware, komen vaak via de fabrikant (bij Lenovo: Lenovo Vantage of Lenovo System Update). Die ziet het script niet. BIOS en firmware kun je het beste niet automatiseren.
- Het is dus normaal als het script weinig of geen updates vindt. Vergelijk het met Instellingen > Windows Update > Geavanceerde opties > Optionele updates.
- Updates die je in Windows Update hebt verborgen worden niet getoond.

## Vereisten

- Windows 10 of Windows 11
- **Windows PowerShell 5.1** (`powershell.exe`, standaard aanwezig). PowerShell 7 wordt niet aanbevolen: de back-upfunctie werkt daar niet betrouwbaar.
- Een werkende internetverbinding en de service *Windows Update*
- Beheerdersrechten, alleen om updates te installeren

## Bestanden in deze repository

| Bestand | Doel |
|---|---|
| `Update-Drivers.ps1` | Het hoofdscript |
| `Update-Drivers-from_list.cmd` | Start het script in updatemodus met je lijst (`drivers-to-update.txt`). Werkt ook als administrator, in de map waar het bestand staat |
| `drivers.txt.TEMPLATE` | Uitleg en voorbeeld van de lijst die `-ExportList` maakt |
| `drivers-to-update.txt.TEMPLATE` | Uitleg en voorbeeld van jouw lijst met updates die geïnstalleerd mogen worden |
| `.gitignore` | Houdt je persoonlijke lijsten, CSV-exports, logbestanden en back-ups uit Git |
| `LICENSE` | MIT-licentie |

## Snel starten

1. Download of clone de repository naar een map waar je schrijfrechten hebt (dus niet `C:\Program Files`).
2. Bekijk eerst wat er geïnstalleerd is (er wordt niets aangepast):

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Update-Drivers.ps1 -ShowInstalled
   ```

3. Zoek driver-updates (kijkmodus, installeert niets):

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Update-Drivers.ps1
   ```

4. Wil je installeren? Start Windows PowerShell **als beheerder** (rechtermuisklik op Start, dan *Terminal (beheerder)*), ga naar de map en voer uit:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Update-Drivers.ps1 -Update
   ```

`-ExecutionPolicy Bypass` geldt alleen voor die ene run. Je hoeft geen systeeminstelling te wijzigen.

## Modi

| Beheerder | `-Update` | Modus | Wat er gebeurt |
|---|---|---|---|
| Ja | Ja | **Update** | Toont de updates en vraagt per update om bevestiging. Maakt eerst een back-up |
| Ja | Nee | Kijken | Toont alleen de updates (standaard) |
| Nee | Ja | Kijken | Installeren is niet mogelijk, het script legt uit hoe je als beheerder start |
| Nee | Nee | Kijken | Toont alleen de updates (standaard) |

## Opties

| Optie | Uitleg |
|---|---|
| `-Update` | Schakelt updatemodus in. Werkt alleen als beheerder |
| `-ExportList <pad>` | Schrijft de gevonden driver-updates naar een tekstbestand |
| `-ImportList <pad>` | Alleen updates op de lijst worden getoond en geïnstalleerd |
| `-ShowInstalled` | Toont geïnstalleerde drivers en stopt |
| `-ExportInstalled <pad>` | Schrijft geïnstalleerde drivers naar een CSV-bestand en stopt |
| `-IncludeMicrosoft` | Neemt bij de twee opties hierboven ook Microsoft-drivers mee |
| `-SkipBackup` | Slaat back-up en herstelpunt over (niet aangeraden) |
| `-BackupPath <pad>` | Map voor de back-ups (standaard `DriverBackups` naast het script) |
| `-LogPath <pad>` | Logbestand (standaard `Update-Drivers.log` naast het script) |

Opties kun je combineren, bijvoorbeeld:

```powershell
.\Update-Drivers.ps1 -Update -ImportList .\drivers-to-update.txt -BackupPath D:\DriverBackups
```

## Geïnstalleerde drivers bekijken of exporteren

```powershell
# Overzicht in de terminal (zonder Microsoft-drivers)
.\Update-Drivers.ps1 -ShowInstalled

# Naar een CSV-bestand (bijvoorbeeld voor Excel), inclusief Microsoft-drivers
.\Update-Drivers.ps1 -ShowInstalled -ExportInstalled .\geinstalleerd.csv -IncludeMicrosoft
```

Deze opties tonen of exporteren alleen en stoppen daarna. Er wordt dan niet naar updates gezocht. `-ExportList`, `-ImportList` en `-Update` worden in die modus genegeerd: `-ExportList` is voor de lijst met *updates*, `-ExportInstalled` voor de lijst met *geïnstalleerde drivers*.

## Werken met lijsten

Zo installeer je alleen de updates die je zelf kiest:

1. **Exporteer** de gevonden updates (kijkmodus):

   ```powershell
   .\Update-Drivers.ps1 -ExportList .\drivers.txt
   ```

   Het bestand wordt alleen gemaakt als er minstens één update is gevonden.

2. **Maak je eigen lijst.** Kopieer `drivers-to-update.txt.TEMPLATE` naar `drivers-to-update.txt` en zet daarin de regels uit `drivers.txt` van de updates die je wilt installeren.
3. **Installeer alleen die updates** (als beheerder):

   ```powershell
   .\Update-Drivers.ps1 -Update -ImportList .\drivers-to-update.txt
   ```

   Of voer `Update-Drivers-from_list.cmd` uit als administrator.

### Formaat van een lijst

Een update per regel:

```
UpdateID;Titel;Fabrikant;Klasse;Datum;MB
```

Alleen het **UpdateID** (het deel voor de eerste `;`) telt. Het UpdateID is een lange code (GUID), dus kopieer regels uit een door het script gemaakte lijst in plaats van ze te typen. Regels die met `#` beginnen en lege regels worden genegeerd. Meer uitleg staat in de `.TEMPLATE`-bestanden.

Updates op de lijst die niet meer beschikbaar zijn (al geïnstalleerd, vervangen of ingetrokken) worden overgeslagen en in het log vermeld. Een lijst die ontbreekt of leeg is geeft een foutmelding voordat er iets gebeurt.

## Back-up en herstelpunt

Voordat de eerste driver wordt geïnstalleerd maakt het script:

1. een **back-up van de huidige drivers van derden** met `Export-WindowsDriver`, in `DriverBackups\<datum-tijd>` naast het script (kan enkele honderden MB tot meer dan 1 GB zijn);
2. een **systeemherstelpunt**. Dit lukt alleen als Systeembeveiliging aan staat en er de afgelopen 24 uur niet al een herstelpunt is gemaakt. Dat is een waarschuwing, geen fout.

Mislukt de back-up, dan wordt er niets geïnstalleerd. Met `-SkipBackup` sla je beide over (niet aangeraden).

### Een driver terugzetten

- Via Apparaatbeheer: kies bij het apparaat *Eigenschappen > Stuurprogramma > Vorig stuurprogramma*.
- Via het systeemherstelpunt.
- Met de back-up: kies in Apparaatbeheer *Stuurprogramma bijwerken > Op mijn computer zoeken* en wijs de map met de back-up aan.

## Het .cmd-bestand

`Update-Drivers-from_list.cmd` start het script in updatemodus met `drivers-to-update.txt`. Klik met rechts op het bestand en kies **Als administrator uitvoeren**.

Het bestand gaat zelf naar de map waar het staat (ook als Windows het start in `C:\Windows\System32`), dus `Update-Drivers.ps1` en `drivers-to-update.txt` moeten in dezelfde map staan.

## Logboek

Standaard schrijft het script naar `Update-Drivers.log` in de map van het script. Bij elke run komt er bij:

- de gebruiker, computer en de gekozen opties
- of er beheerdersrechten waren en in welke modus het draaide
- de gevonden updates
- de back-up en het herstelpunt
- per update of die is gelukt of mislukt, met resultaatcode en HRESULT
- overgeslagen updates, een eventuele stop door de gebruiker en of een herstart nodig is

## Veelvoorkomende problemen

| Probleem | Oplossing |
|---|---|
| Het script vindt weinig of geen updates | Normaal: het ziet alleen wat Windows Update aanbiedt. Fabrikantdrivers (NVIDIA, Lenovo, BIOS) komen via de fabrikant |
| "Zoeken via Windows Update is mislukt" | Controleer je internetverbinding en of de service *Windows Update* niet is uitgeschakeld |
| "Het uitvoeren van scripts is uitgeschakeld" | Start het script met `-ExecutionPolicy Bypass` (zie Snel starten) of via het .cmd-bestand. Heb je het gedownload, probeer dan eerst `Unblock-File .\Update-Drivers.ps1` |
| Back-up mislukt | Start Windows PowerShell (`powershell.exe`) als beheerder en controleer of er genoeg schijfruimte is. Met `-SkipBackup` ga je op eigen risico door |
| Geen herstelpunt gemaakt | Zet Systeembeveiliging aan voor de C-schijf, of er is de afgelopen 24 uur al een herstelpunt gemaakt |
| Er is geen bestand gemaakt met `-ExportList` | Het bestand wordt alleen gemaakt als er updates zijn. Voor de geïnstalleerde drivers gebruik je `-ExportInstalled` |

## Let op

- Een verkeerde driver kan het systeem onstabiel maken. Draai het script eerst in kijkmodus en wees voorzichtig met video-, netwerk- en chipsetdrivers.
- Sommige updates vragen om een herstart. Het script meldt dat aan het eind, maar herstart zelf niet.
- Het script accepteert automatisch de licentievoorwaarden (EULA) van de update die je bevestigt.
- Gebruik op eigen risico en controleer de lijst voordat je bevestigt.

## Privacy en Git

Je eigen lijsten (`drivers.txt`, `drivers-to-update.txt`), CSV-exports, het logbestand en de back-ups bevatten welke hardware en drivers je hebt. Het meegeleverde `.gitignore` sluit daarom alle `.txt`-, `.csv`- en `.log`-bestanden uit, en ook de map `DriverBackups`. De `.TEMPLATE`-bestanden worden wel meegenomen.

## Licentie

Dit project valt onder de [MIT-licentie](LICENSE).
