# Update-Drivers

Een PowerShell-script (met .cmd-starters) dat **geïnstalleerde drivers** toont en **driver-updates** zoekt via Windows Update. Je kiest **per update** of die geïnstalleerd wordt. Je kunt de gevonden updates exporteren naar een lijst, die lijst aanpassen en daarna alleen de updates op die lijst installeren.

## Kenmerken

- **Standaard kijkmodus**: zonder extra opties wordt er niets geïnstalleerd.
- **Beheerderscontrole**: installeren werkt alleen met `-Update` én beheerdersrechten. Bij elke start meldt het script duidelijk in welke modus het draait, en onder welk account.
- **Per update bevestigen**: Ja / Nee / Alles hierna / Stoppen.
- **Back-up vooraf**: voor de eerste installatie worden de huidige drivers geëxporteerd en wordt een systeemherstelpunt gemaakt.
- **Overzicht van geïnstalleerde drivers**, op het scherm of als CSV-bestand.
- **Lijsten**: exporteer de gevonden updates (`-ExportList`) en gebruik een lijst als filter (`-ImportList`).
- **Aparte bestanden per soort run**: logboek en uitvoer krijgen automatisch `_admin` of `_user` in de naam.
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
- Beheerdersrechten, alleen om updates te installeren (zoeken en het overzicht werken ook zonder)

## Bestanden in deze repository

| Bestand | Doel |
|---|---|
| `Update-Drivers.ps1` | Het hoofdscript |
| `Update-Drivers-view.cmd` | Kijkmodus: zoekt updates en maakt een lijst (`drivers_admin.txt` of `drivers_user.txt`) |
| `Update-Drivers-update_admin.cmd` | Alle gevonden updates, per update bevestigen. **Als administrator** starten |
| `Update-Drivers-from_list_admin.cmd` | Alleen de updates uit `drivers-to-update-admin.txt`. **Als administrator** starten |
| `drivers.txt.TEMPLATE` | Uitleg en voorbeeld van de lijst die `-ExportList` maakt |
| `drivers-to-update-admin.txt.TEMPLATE` | Uitleg en voorbeeld van jouw lijst met updates die geïnstalleerd mogen worden |
| `.gitignore` | Houdt je persoonlijke lijsten, CSV-exports, logbestanden en back-ups uit Git |
| `LICENSE` | MIT-licentie |

## Snel starten

1. Download of clone de repository naar een map waar je schrijfrechten hebt (dus niet `C:\Program Files`).
2. Bekijk eerst wat er geïnstalleerd is (er wordt niets aangepast):

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Update-Drivers.ps1 -ShowInstalled
   ```

3. Zoek driver-updates (kijkmodus, installeert niets): dubbelklik op `Update-Drivers-view.cmd`, of:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Update-Drivers.ps1
   ```

4. Wil je installeren? Start Windows PowerShell **als beheerder** (rechtermuisklik op Start, dan *Terminal (beheerder)*), ga naar de map en voer uit:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Update-Drivers.ps1 -Update
   ```

   Of start `Update-Drivers-update_admin.cmd` als administrator.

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
| `-ExportList <pad>` | Schrijft de gevonden driver-updates naar een tekstbestand. Er komt `_admin` of `_user` in de naam |
| `-ImportList <pad>` | Alleen updates op de lijst worden getoond en geïnstalleerd. Deze naam blijft ongewijzigd |
| `-ShowInstalled` | Toont geïnstalleerde drivers en stopt |
| `-ExportInstalled <pad>` | Schrijft geïnstalleerde drivers naar een CSV-bestand en stopt. Er komt `_admin` of `_user` in de naam |
| `-IncludeMicrosoft` | Neemt bij de twee opties hierboven ook Microsoft-drivers mee |
| `-SkipBackup` | Slaat back-up en herstelpunt over (niet aangeraden) |
| `-BackupPath <pad>` | Map voor de back-ups (standaard `DriverBackups` naast het script) |
| `-LogPath <pad>` | Logbestand (standaard `Update-Drivers_admin.log` of `Update-Drivers_user.log` naast het script) |

Opties kun je combineren, bijvoorbeeld:

```powershell
.\Update-Drivers.ps1 -Update -ImportList .\drivers-to-update-admin.txt -BackupPath D:\DriverBackups
```

## Bestandsnamen: `_admin` en `_user`

Het script voegt aan de naam van het **logboek** en van de **uitvoer** automatisch een achtervoegsel toe, afhankelijk van hoe het is gestart:

| Gestart | Achtervoegsel | Lijst (`-ExportList .\drivers.txt`) | CSV (`-ExportInstalled .\geinstalleerd.csv`) | Logboek |
|---|---|---|---|---|
| Met beheerdersrechten (als administrator) | `_admin` | `drivers_admin.txt` | `geinstalleerd_admin.csv` | `Update-Drivers_admin.log` |
| Zonder beheerdersrechten | `_user` | `drivers_user.txt` | `geinstalleerd_user.csv` | `Update-Drivers_user.log` |

- Het achtervoegsel komt voor de extensie en geldt **altijd**, ook voor een eigen naam: `-LogPath D:\Logs\drivers.log` wordt `D:\Logs\drivers_admin.log`.
- Staat het juiste achtervoegsel er al in, dan wordt het niet dubbel toegevoegd.
- Het script meldt bij de start onder welk account het draait, welke achtervoegsel het gebruikt, en waarschuwt als het een opgegeven naam heeft aangepast.
- Het achtervoegsel hangt af van de **rechten van het draaiende proces**, niet van de naam van het account. Een administratoraccount dat niet als administrator is gestart, geeft dus `_user`.
- Een lijst die je zelf met `-ImportList` opgeeft, krijgt **geen** achtervoegsel: dat is invoer, geen uitvoer.
- De map met back-ups (`DriverBackups\<datum-tijd>`) krijgt geen achtervoegsel: die wordt alleen gemaakt bij installeren, en dat kan alleen als administrator.
- De lijst bevat bovenaan een regel `Gemaakt als: <account> (type: admin of user)`.

## Geïnstalleerde drivers bekijken of exporteren

```powershell
# Overzicht in de terminal (zonder Microsoft-drivers)
.\Update-Drivers.ps1 -ShowInstalled

# Naar een CSV-bestand (bijvoorbeeld voor Excel), inclusief Microsoft-drivers
.\Update-Drivers.ps1 -ShowInstalled -ExportInstalled .\geinstalleerd.csv -IncludeMicrosoft
```

Het CSV-bestand heet dan `geinstalleerd_admin.csv` of `geinstalleerd_user.csv`. Deze opties tonen of exporteren alleen en stoppen daarna. Er wordt dan niet naar updates gezocht. `-ExportList`, `-ImportList` en `-Update` worden in die modus genegeerd: `-ExportList` is voor de lijst met *updates*, `-ExportInstalled` voor de lijst met *geïnstalleerde drivers*.

## Werken met lijsten

Zo installeer je alleen de updates die je zelf kiest:

1. **Exporteer** de gevonden updates (kijkmodus):

   ```powershell
   .\Update-Drivers.ps1 -ExportList .\drivers.txt
   ```

   Dat maakt `drivers_admin.txt` of `drivers_user.txt`. Dubbelklikken op `Update-Drivers-view.cmd` doet hetzelfde. Het bestand wordt alleen gemaakt als er minstens één update is gevonden.

2. **Maak je eigen lijst.** Kopieer `drivers-to-update-admin.txt.TEMPLATE` naar `drivers-to-update-admin.txt` en zet daarin de regels uit de geëxporteerde lijst van de updates die je wilt installeren.
3. **Installeer alleen die updates** (als beheerder):

   ```powershell
   .\Update-Drivers.ps1 -Update -ImportList .\drivers-to-update-admin.txt
   ```

   Of start `Update-Drivers-from_list_admin.cmd` als administrator.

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

## De .cmd-bestanden

| Bestand | Starten | Wat het doet | Uitvoer |
|---|---|---|---|
| `Update-Drivers-view.cmd` | Normaal **of** als administrator | Kijkmodus, maakt een lijst met updates | `drivers_user.txt` / `drivers_admin.txt` en het log |
| `Update-Drivers-update_admin.cmd` | **Als administrator** | `-Update`: alle gevonden updates, per update bevestigen | `Update-Drivers_admin.log` |
| `Update-Drivers-from_list_admin.cmd` | **Als administrator** | `-Update -ImportList drivers-to-update-admin.txt` | `Update-Drivers_admin.log` |

Klik voor de administrator-varianten met rechts op het bestand en kies **Als administrator uitvoeren**. Alle bestanden gaan zelf naar de map waar ze staan (ook als Windows ze start in `C:\Windows\System32`), dus `Update-Drivers.ps1` en de lijst moeten in dezelfde map staan.

Er is geen `_user`-variant voor installeren: drivers installeren vraagt altijd om beheerdersrechten.

## Logboek

Standaard schrijft het script naar `Update-Drivers_admin.log` of `Update-Drivers_user.log` in de map van het script (zie [Bestandsnamen](#bestandsnamen-_admin-en-_user)). Bij elke run komt er bij:

- de gebruiker, computer, of er beheerdersrechten waren, het achtervoegsel en de gekozen opties
- in welke modus het draaide
- de gevonden updates
- de back-up en het herstelpunt
- per update of die is gelukt of mislukt, met resultaatcode en HRESULT
- overgeslagen updates, een eventuele stop door de gebruiker en of een herstart nodig is

## Veelvoorkomende problemen

| Probleem | Oplossing |
|---|---|
| Het script vindt weinig of geen updates | Normaal: het ziet alleen wat Windows Update aanbiedt. Fabrikantdrivers (NVIDIA, Lenovo, BIOS) komen via de fabrikant |
| "Zoeken via Windows Update is mislukt" | Controleer je internetverbinding en of de service *Windows Update* niet is uitgeschakeld |
| "Het uitvoeren van scripts is uitgeschakeld" | Start het script met `-ExecutionPolicy Bypass` (zie Snel starten) of via een .cmd-bestand. Heb je het gedownload, probeer dan eerst `Unblock-File .\Update-Drivers.ps1` |
| Ik vind mijn lijst, CSV of logbestand niet | De naam heeft `_admin` of `_user` gekregen. Zoek naar `drivers_*.txt`, `geinstalleerd_*.csv` en `Update-Drivers_*.log` in de map van het script |
| Back-up mislukt | Start Windows PowerShell (`powershell.exe`) als beheerder en controleer of er genoeg schijfruimte is. Met `-SkipBackup` ga je op eigen risico door |
| Geen herstelpunt gemaakt | Zet Systeembeveiliging aan voor de C-schijf, of er is de afgelopen 24 uur al een herstelpunt gemaakt |
| Er is geen bestand gemaakt met `-ExportList` | Het bestand wordt alleen gemaakt als er updates zijn. Voor de geïnstalleerde drivers gebruik je `-ExportInstalled` |

## Let op

- Een verkeerde driver kan het systeem onstabiel maken. Draai het script eerst in kijkmodus en wees voorzichtig met video-, netwerk- en chipsetdrivers.
- Sommige updates vragen om een herstart. Het script meldt dat aan het eind, maar herstart zelf niet.
- Het script accepteert automatisch de licentievoorwaarden (EULA) van de update die je bevestigt.
- Gebruik op eigen risico en controleer de lijst voordat je bevestigt.

## Privacy en Git

Je eigen lijsten (`drivers_admin.txt`, `drivers_user.txt`, `drivers-to-update-admin.txt`), CSV-exports (`geinstalleerd_*.csv`), de logbestanden en de back-ups bevatten welke hardware en drivers je hebt. Het meegeleverde `.gitignore` sluit daarom alle `.txt`-, `.csv`- en `.log`-bestanden uit, en ook de map `DriverBackups`. De `.TEMPLATE`-bestanden worden wel meegenomen.

## Licentie

Dit project valt onder de [MIT-licentie](LICENSE).
