# Onderhoud van Stats GUI Integrated

Hoe je een update maakt, test en publiceert. Voer alle commando's uit in PowerShell, in de projectmap:

```powershell
cd C:\Users\daanh\FactorioMods\StatsGui-Integrated
```

## Een update maken

### 1. Wijzigen

Pas de code aan. Onder "Waar staat wat" zie je welk bestand je nodig hebt.

### 2. Versie en changelog

Verhoog `version` in `info.json`. Een versienummer kun je maar één keer publiceren.

| Soort wijziging | Voorbeeld |
|---|---|
| Fout hersteld of tekst aangepast | 1.0.0 → 1.0.1 |
| Nieuwe functie of instelling | 1.0.0 → 1.1.0 |
| Grote verandering die spelers moeten weten | 1.0.0 → 2.0.0 |

Zet een nieuw blok **bovenaan** `changelog.txt`:

```text
---------------------------------------------------------------------------------------------------
Version: 1.0.1
Date: 2027-01-15
  Bugfixes:
    - Fixed that ...
```

Factorio is hier streng in:

- De streepjeslijn is precies 99 tekens lang.
- Elk versienummer staat maar één keer in het bestand.
- Gebruik spaties, geen tabs, en laat geen spaties achter aan het einde van een regel.
- Kopjes springen 2 spaties in, regels 4 spaties.

### 3. Committen

De ZIP wordt gemaakt van de laatste commit. Wat je niet hebt gecommit, zit er dus niet in.

```powershell
git add -A
```

```powershell
git commit -m "Korte omschrijving in het Engels"
```

### 4. Testen

Sluit Factorio en start daarna de losse testomgeving. Die gebruikt je eigen mods en saves niet.

```powershell
.\tools\mod.ps1 test
```

Loop de lijst "Bij iedere nieuwe versie" in [testchecklist.md](testchecklist.md) na. De mod in je eigen Factorio proberen kan ook. Dit maakt eerst een back-up in `C:\Users\daanh\FactorioMods\backups`:

```powershell
.\tools\mod.ps1 install
```

### 5. Publiceren

Maak de ZIP in de map `build`:

```powershell
.\tools\mod.ps1 build
```

Zet de code op GitHub:

```powershell
git push origin main
```

Upload daarna de ZIP:

1. Open de [modpagina](https://mods.factorio.com/mod/StatsGui-Integrated) en log in.
2. Kies **Edit releases** en voeg de nieuwe ZIP toe.
3. Controleer de versie en de tab **Changelog** op de openbare pagina.

Tekst of screenshots wijzigen gaat via **Edit info**. Daar is geen nieuwe versie voor nodig. Werk dan ook [mod-portal.md](mod-portal.md) bij. De kleine afbeelding (`thumbnail.png`) zit in de ZIP en verandert alleen met een nieuwe versie.

## Waar staat wat

| Bestand | Inhoud |
|---|---|
| `info.json` | Naam, versie, Factorio-versie en afhankelijkheden |
| `groups.lua` | De groepen en statistieken: volgorde, iconen, breedte en standaardwaarden |
| `settings.lua` | De instellingen; die van groepen en statistieken volgen uit `groups.lua` |
| `constants.lua` | Vaste maten, en de tijden voor de netwerkkeuze |
| `control.lua` | Reageert op gebeurtenissen in het spel; ververst elke seconde |
| `scripts/dashboard.lua` | Bouwt en ververst het paneel van elke groep |
| `scripts/panel-layout.lua` | Berekent de afmeting en de plek van de panelen |
| `scripts/dashboard-migration.lua` | Zet de panelen van 1.2.0 en het dashboard van 1.1.0 om |
| `scripts/quick-settings.lua` | De knop in de modbalk en het venster Quick settings |
| `scripts/electric-network.lua` | Bepaalt welk stroomnetwerk een speler ziet |
| `scripts/stats.lua`, `scripts/stats/` | De waarde van elke statistiek, per categorie |
| `scripts/metrics.lua` | Bepaalt welke statistieken nodig zijn en wanneer ze worden ververst |
| `scripts/cells.lua` | Maakt van de gekozen statistieken en producten de cellen van een paneel |
| `scripts/scan.lua` | Telt gebouwen in kleine blokken, hooguit een blok per tick |
| `scripts/counters.lua` | Telt gebeurtenissen: raketten, doden, verloren gebouwen en afstand |
| `scripts/selections.lua`, `scripts/selection-settings.lua` | De gekozen producten, en de keuzelijsten in Quick settings |
| `scripts/production-flow.lua` | Leest productie en verbruik per periode en kwaliteit |
| `scripts/logistic-network.lua` | Bepaalt welk logistiek netwerk een speler ziet |
| `scripts/surfaces.lua` | De gegenereerde delen en de naam van een planeet of platform |
| `scripts/tooltips.lua` | De tooltips, met eenheid, periode en herkomst |
| `scripts/sensor/` | De berekeningen van de originele mod, gebruikt door `stats.lua` |
| `scripts/external-sensors.lua` | Statistieken van andere mods |
| `scripts/player-data.lua` | Leest de instellingen per speler en zet gegevens van oude versies om |
| `graphics/quick-settings.png` | Het icoon, gemaakt met `tools/make-icon.py` |
| `locale/` | Teksten en vertalingen; `locale/en` is de basis |

### Een statistiek of groep toevoegen

1. Voeg de statistiek of groep toe aan `groups.lua`.
2. Voeg de berekening toe aan het bestand van de categorie in `scripts/stats/`. In `groups.lua` bepalen `scope` (wie dezelfde waarde deelt), `rate` (hoe vaak) en `scan` (welke telronde) wanneer die draait.
3. Voeg de teksten toe aan `locale/en`:

| Voor | Onder | Tekst |
|---|---|---|
| Statistiek | `[statsgui]` | de naam uit `label` |
| Statistiek | `[mod-setting-name]` | `statsgui-show-sensor-<naam>` |
| Groep | `[statsgui]` | `group-<naam>` |
| Groep | `[mod-setting-name]` | `statsgui-show-group-<naam>` |
| Groep | `[string-mod-setting]` | `statsgui-panel-layout-<naam>-horizontal` en `-vertical` |
| Groep | `[string-mod-setting]` | `statsgui-panel-position-<naam>-top-left`, `-top-right`, `-left-side` en `-right-side` |

Is de naam van een groep langer dan ongeveer 11 tekens, zoals Environment? Geef de groep dan in `groups.lua` een `header_width`, bijvoorbeeld 112. De naam wordt nooit afgekapt, maar zonder deze waarde klopt de berekende breedte niet en kunnen panelen elkaar iets overlappen.

Het paneel, de instellingen voor positie en layout, de categorie in Quick settings en de resetknoppen komen er daarna vanzelf bij.

### Hoe de metingen werken

- Alleen statistieken die een verbonden speler ziet, worden berekend. Spelers in hetzelfde team en op dezelfde planeet delen een waarde.
- Tellingen over een hele planeet gaan in blokken van 256 tegels. Een vol blok wordt tot 16 tegels gesplitst. Alleen gegenereerde delen van de kaart tellen mee.
- De gebeurtenis voor elke tick is alleen actief zolang er iets te tellen is. Roep na het laden altijd `scan.register` aan, anders lopen server en speler uit elkaar.
- De getallen staan onder "COUNTING" in `constants.lua`.

### Hoe de plaatsing werkt

- Een versleept paneel heeft een `placement`: de afstand tot de dichtstbijzijnde schermranden.
- Een ander paneel heeft een `slot`: de afstand tot het begin van zijn standaardpositie (`regions` in `panel-layout.lua`).
- Slepen en Reset layout van één paneel verplaatsen nooit een ander paneel.
- Een wijziging in positie, layout, zichtbaarheid of statistieken laat alle niet-versleepte panelen opnieuw aansluiten. Waarden doen dat nooit: `structure` hangt alleen van instellingen af.
- Verandert de interface van Factorio (`key` in `get_area`), dan sluiten alle niet-versleepte panelen opnieuw aan.
- Is er geen plek meer, dan overlappen panelen zo dat hun greep zichtbaar blijft.
- Factorio geeft de maten van zijn interface niet door. De mod telt op wat zichtbaar is, met de maten `block_...` en `button_...` in `constants.lua`.
- Bij het aanwijzen van een gebouw verandert alleen `visible` van panelen in de infokolom. Ze komen terug na `hover_delay` ticks.

### Hoe de netwerkkeuze werkt

- Het hoofdnetwerk is het netwerk met het hoogste verbruik. De mod vergelijkt **geleverde** stroom, want de gevraagde stroom loopt bij een storing op tot vele malen het normale verbruik.
- Alle palen doorzoeken gebeurt alleen als er geen bekend netwerk is, en dan hooguit elke 10 seconden.
- Elke 5 minuten zoekt de mod in stroken van 128 tegels naar een groter netwerk. Dat moet twee controles achter elkaar meer dan twee keer zo groot zijn.
- De mod onthoudt het hoogste verbruik van het hoofdnetwerk en laat dat per controle 10% zakken. Daardoor veroorzaakt stilstand geen wissel.
- Een handmatige keuze wordt nooit vervangen.

De getallen staan onderaan in `constants.lua`.

## Niet wijzigen

- **`name` in `info.json`**: met een andere naam is het voor Factorio een andere mod.
- **De namen van instellingen** (`statsgui-...`): anders raken spelers hun keuzes kwijt.
- **De remote interface `StatsGui`** in `control.lua`: andere mods gebruiken die.
- **De verborgen instellingen** `statsgui-single-line`, `statsgui-position`, `statsgui-layout` en `statsgui-layout-<groep>`: die nemen de keuzes uit oudere versies over.
- **`LICENSE`**: de copyrightregel van raiguard moet blijven staan.

## Na een update van Factorio

Bij een kleine update (2.1.x) is meestal niets nodig. Start wel de testomgeving en controleer:

- Sluiten de panelen rechts nog aan op het minimappaneel? Zo niet, pas `side_panel_width` in `constants.lua` aan.
- Sluit Right side aan op de minimap, ook met pins en in Remote view? Dat regelen de maten `block_...`.
- Staat het goed in Remote view? Dat regelen `remote_view_top` en `remote_view_border`.
- Klopt de ruimte voor de FPS/UPS-indicator en de klok? Dat regelen `indicator_margin` en `indicator_line_height`.
- Blijft een verplaatst paneel binnen beeld, en blijven de waarden staan bij ver- en ontgrendelen? De maten staan onder "dimensions of the panels" in `constants.lua`.
- Komen de stroomwaarden overeen met het eigen stroomvenster van Factorio?
- Zijn alle iconen zichtbaar?

Bij een grote update (bijvoorbeeld 2.2):

1. Lees de wijzigingen in de [API-documentatie](https://lua-api.factorio.com/latest/).
2. Controleer dat [flib](https://mods.factorio.com/mod/flib) beschikbaar is voor die versie.
3. Pas `factorio_version` en de `base`-afhankelijkheid in `info.json` aan.
4. Loop de hele testchecklist na.

## Wijzigingen van de originele mod overnemen

De originele mod staat als `upstream` ingesteld. Je kunt er alleen van ophalen, niet naartoe pushen.

```powershell
git fetch upstream
```

```powershell
git log --oneline v1.7.0..upstream/trunk
```

Neem alleen over wat je nodig hebt, met het nummer uit die lijst:

```powershell
git cherry-pick <nummer>
```

Een conflict is waarschijnlijk in `scripts/stats-gui.lua` (bestaat hier niet meer), `settings.lua`, `info.json` en `changelog.txt`, want die zijn in deze fork aangepast. Afbreken kan met `git cherry-pick --abort`. Vermeld overgenomen wijzigingen in de changelog.

## Meldingen van spelers

Meldingen komen binnen via [GitHub Issues](https://github.com/Daandriks/StatsGui-Integrated/issues) en de tab **Discussion** op de modpagina. Vraag om:

- de versie van Factorio en van de mod;
- het bestand `factorio-current.log`;
- een screenshot;
- de andere mods, en of het probleem zonder die mods ook optreedt.

## Als er iets misgaat

- **De mod uit je eigen Factorio halen** en de originele mod terugzetten zoals die stond:

  ```powershell
  .\tools\mod.ps1 uninstall
  ```

- **Een fout in een gepubliceerde versie**: maak een nieuwe versie met de oplossing. Een commit terugdraaien kan met `git revert <nummer>`.
- **Een save of modlijst terugzetten**: sluit Factorio en kopieer het bestand uit de nieuwste map in `C:\Users\daanh\FactorioMods\backups`.
- **Logbestand**: `%APPDATA%\Factorio\factorio-current.log`, of `.test\data\factorio-current.log` voor de testomgeving.

Zet nooit wachtwoorden, API-sleutels of tokens in het project. De repository is openbaar.
