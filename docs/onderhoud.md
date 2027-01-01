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
| `scripts/dashboard-migration.lua` | Zet het dashboard van 1.1.0 om naar losse panelen |
| `scripts/quick-settings.lua` | De knop in de modbalk en het venster Quick settings |
| `scripts/electric-network.lua` | Bepaalt welk stroomnetwerk een speler ziet |
| `scripts/stats.lua` | De waarde van elke statistiek |
| `scripts/sensor/` | De berekeningen van de originele mod, gebruikt door `stats.lua` |
| `scripts/external-sensors.lua` | Statistieken van andere mods |
| `scripts/player-data.lua` | Leest de instellingen per speler en zet gegevens van oude versies om |
| `graphics/quick-settings.png` | Het icoon, gemaakt met `tools/make-icon.py` |
| `locale/` | Teksten en vertalingen; `locale/en` is de basis |

### Een statistiek of groep toevoegen

1. Voeg de statistiek of groep toe aan `groups.lua`.
2. Voeg de berekening toe aan `scripts/stats.lua`.
3. Voeg de teksten toe aan `locale/en`:

| Voor | Onder | Tekst |
|---|---|---|
| Statistiek | `[statsgui]` | de naam uit `label` |
| Statistiek | `[mod-setting-name]` | `statsgui-show-sensor-<naam>` |
| Groep | `[statsgui]` | `group-<naam>` |
| Groep | `[mod-setting-name]` | `statsgui-show-group-<naam>` |
| Groep | `[string-mod-setting]` | `statsgui-layout-<naam>-default`, `-horizontal` en `-vertical` |

Is de naam van een groep langer dan ongeveer 11 tekens, zoals Environment? Geef de groep dan in `groups.lua` een `header_width`, bijvoorbeeld 112. De naam wordt nooit afgekapt, maar zonder deze waarde klopt de berekende breedte niet en kunnen panelen elkaar iets overlappen.

Het paneel, de positie, de layoutinstelling, de categorie in Quick settings en de resetknoppen komen er daarna vanzelf bij.

### Hoe de plaatsing werkt

- Een versleept paneel heeft een `placement`: de afstand tot de dichtstbijzijnde schermranden.
- Een ander paneel heeft een `slot`: de afstand tot de standaardhoek. Verborgen panelen houden hun slot, zodat ze op dezelfde plek terugkomen.
- Alleen het paneel dat verandert, zoekt zo nodig een nieuw slot. Andere panelen schuiven nooit mee.
- Alleen als het scherm of een algemene instelling verandert, krijgen alle niet-versleepte panelen samen een nieuw slot.
- Is er geen plek meer, dan overlappen panelen zo dat hun greep zichtbaar blijft.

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
- **De verborgen instelling `statsgui-single-line`**: die neemt de keuze van spelers van de originele mod over.
- **`LICENSE`**: de copyrightregel van raiguard moet blijven staan.

## Na een update van Factorio

Bij een kleine update (2.1.x) is meestal niets nodig. Start wel de testomgeving en controleer:

- Sluiten de panelen rechts nog aan op het minimappaneel? Zo niet, pas `side_panel_width` in `constants.lua` aan.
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
