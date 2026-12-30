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
| `settings.lua` | De instellingen en hun standaardwaarden |
| `constants.lua` | Lijst van statistieken, iconen en vaste maten |
| `control.lua` | Reageert op gebeurtenissen in het spel; ververst elke seconde |
| `scripts/stats-gui.lua` | Bouwt en plaatst het paneel |
| `scripts/player-data.lua` | Leest de instellingen per speler |
| `scripts/sensor/` | De berekening van elke statistiek |
| `locale/` | Teksten en vertalingen; `locale/en` is de basis |

Een statistiek toevoegen vraagt om een bestand in `scripts/sensor/`, een regel en een icoon in `constants.lua`, en teksten in `locale/en`.

## Niet wijzigen

- **`name` in `info.json`**: met een andere naam is het voor Factorio een andere mod.
- **De namen van instellingen** (`statsgui-...`): anders raken spelers hun keuzes kwijt.
- **De remote interface `StatsGui`** in `control.lua`: andere mods gebruiken die.
- **De verborgen instelling `statsgui-single-line`**: die neemt de keuze van spelers van de originele mod over.
- **`LICENSE`**: de copyrightregel van raiguard moet blijven staan.

## Na een update van Factorio

Bij een kleine update (2.1.x) is meestal niets nodig. Start wel de testomgeving en controleer:

- Sluit het paneel rechts nog aan op het minimappaneel? Zo niet, pas `side_panel_width` in `constants.lua` aan.
- Staat het goed in Remote view? Dat regelen `remote_view_top` en `remote_view_border`.
- Klopt de ruimte voor de FPS/UPS-indicator en de klok? Dat regelen `indicator_margin` en `indicator_line_height`.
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

Een conflict is waarschijnlijk in `scripts/stats-gui.lua`, `settings.lua`, `info.json` en `changelog.txt`, want die zijn in deze fork aangepast. Afbreken kan met `git cherry-pick --abort`. Vermeld overgenomen wijzigingen in de changelog.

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
