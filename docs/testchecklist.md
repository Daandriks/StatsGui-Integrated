# Testchecklist Stats GUI Integrated 1.3.0

Bijgewerkt op 2027-01-01, Factorio 2.1.28 (Windows, Steam).

- `[x]` = uitgevoerd en geslaagd.
- `[ ]` = nog niet uitgevoerd.

Alle tests zijn gedaan in losse testomgevingen en op kopieën van saves. De tests van oudere versies staan in de Git-geschiedenis van dit bestand.

## 1. Uitgevoerd

### Bestaande dashboards

- [x] 36 opstellingen in 1.2.1 en 1.3.0 naast elkaar, 1540 regels interface vergeleken: een verschil, Evolution 34,76% tegen 34,75% door het nieuwe ritme van 5 seconden
- [x] Zes dashboards opgeslagen in 1.2.1 en geopend in 1.3.0, ook versleept, verticaal, ontgrendeld en zonder titels: geen verschil in opbouw, plek of maat
- [x] Twintig oudere saves (Stats GUI 1.7.0, 1.0.0, 1.1.0, 1.2.0 en een eigen save) omgezet door 1.2.1 en 1.3.0: dezelfde uitkomst

### Uitgeschakeld is niet meten

- [x] Alles nieuw uit: alleen de elf statistieken van 1.2.1 worden berekend, geen telrondes en geen gebeurtenis per tick
- [x] Dashboard uit: geen enkele berekening

### Waarden

- [x] Per categorie vergeleken met eigen tellingen of de statistiek van het spel, waaronder kwaliteit, labs, turrets, ghosts, ontbrekende materialen, treinen, robots, voorraad, kills en vervuiling
- [x] Accu's die leeglopen, opslagkist met rode balk, lopen, rijden, een echte aanval van bijters
- [x] Logistiek netwerk kiezen, kwijtraken en terug naar automatisch
- [x] Nauvis, Vulcanus, Gleba, Fulgora, Aquilo en een ruimteplatform
- [x] Remote view, editor, toeschouwer en spelen zonder personage
- [x] Producten uit andere mods, en producten van een mod die daarna is verwijderd

### Plaatsing

- [x] 200 opstellingen met alles aan op tien schermformaten: geen paneel bedekt de minimap of de modbalk. In 22 opstellingen is een paneel groter dan het scherm zelf; dan loopt het onderaan uit beeld
- [x] 80 dashboards van 1.2.1 op tien schermformaten: dezelfde plaatsen als in 1.2.1

### Bediening met echte muisklikken (1920x1080, schaal 100%)

- [x] Alle nieuwe statistieken in de negen categorieën: elk vakje wijzigt precies zijn eigen instelling
- [x] Productie, verbruik, nettobalans en doel los aan en uit
- [x] Items, vloeistoffen, recepten, voorraad en science packs kiezen, en verwijderen met de prullenbak en rechtsklikken
- [x] Meetperiode, kwaliteit per product en voor science packs, alle science packs tegelijk
- [x] Productiedoel en minimumvoorraad typen: rood eronder, normaal erboven
- [x] Logistiek netwerk kiezen met een roboport, stroomnet met een paal, en automatisch aan en uit
- [x] Horizontal en Vertical, de vier standaardposities, verslepen, Reset layout en Reset all layouts
- [x] Tooltip van een telling: hoe lang geleden de laatste volledige telling was, loopt elke seconde mee
- [x] Hersteld: een wisselend netwerk sloot de itemkiezer en onderbrak het typen in Quick settings. Oude en nieuwe code vergeleken

### Opslaan en multiplayer

- [x] Keuzes die met de muis zijn gemaakt, opgeslagen en weer geladen: 149 instellingen, alle keuzelijsten, beide netwerken en alle paneelposities gelijk

- [x] Opslaan halverwege een telronde en weer laden: dezelfde 117 waarden
- [x] Lokale server met een speler: sterven, andere planeet, ander team; 99 waarden gelijk op server en speler, geen desync
- [x] Met de eigen modlijst, en met alleen flib zonder Space Age

### Rekentijd in een fabriek van 189.900 gebouwen

| | 1.2.1 | 1.3.0, zelfde selectie | 1.3.0, gebruikelijke selectie | 1.3.0, alles aan |
|---|---|---|---|---|
| Gemiddeld per tick | 0,009 ms | 0,007 ms | 0,09 ms | 0,24 ms |
| Zwaarste tick | 0,74 ms | 0,49 ms | 0,92 ms | 3,1 ms |

- Een tick duurt 16,7 ms. De zwaarste tick met alles aan is de verversing, een keer per seconde.
- Het doel van 0,3 ms gemiddeld is gehaald. Het doel van 0,7 ms voor een telblok niet altijd: met alles aan was 1% zwaarder dan 0,85 ms, met een uitschieter van 1,5 ms.
- Met alles aan duurt de ronde van beschadigde gebouwen in deze fabriek langer dan de streeftijd van een minuut: ongeveer twee minuten.

## 2. Nog niet getest

- [ ] Multiplayer met twee of meer spelers tegelijk, ook op verschillende planeten
- [ ] Andere talen dan Engels in beeld
- [ ] Linux en macOS

## 3. Bekende beperkingen

- Niet alle 103 statistieken passen tegelijk verticaal op een scherm. Dan overlappen panelen. De 103 zijn de 100 geplande statistieken, plus Research finished, Evolution en Pollution die ook in General blijven staan.
- Een versleept paneel blijft op zijn plek als het groeit, net als in 1.2.1. Het kan dan een ander versleept paneel bedekken.
- Staat Quick settings open tijdens het opslaan, dan kan het na het laden achter een paneel liggen. Opnieuw openen zet het vooraan.
- Gebeurtenissen zoals raketten per uur, doden, afstand en verloren gebouwen tellen vanaf de installatie van 1.3.0.
- Munitieverbruik telt ook munitie mee die in recepten wordt gebruikt.
- Bij meerdere teams tellen bomen en rotsen die een ander team voor sloop markeert mee.
- Ligt een stuk kaart extreem ver weg, dan duurt het zoeken naar een groter stroomnetwerk heel lang. Dat was in 1.2.1 ook zo.
- Teruggaan naar een oudere versie met een save van 1.3.0 wordt niet ondersteund.
- De overige beperkingen van 1.2.1 gelden nog: zie README.md.

## 4. Bij iedere nieuwe versie

1. Controleer dat het versienummer in `info.json` en `changelog.txt` gelijk is en maar één keer in de changelog staat.
2. Start de losse testomgeving met `tools\mod.ps1 test`.
3. Open de changelog in het modmenu.
4. Controleer per groep de vier standaardposities, Horizontal en Vertical, verplaatsen, verbergen en Reset layout. Controleer ook Quick settings, tooltips, een trein, een tussenfilm, Remote view en pins. Wijs met Right side een gebouw aan.
5. Kies een stroomnetwerk, een logistiek netwerk en een paar producten. Ga naar een andere planeet en terug.
6. Zoek in `factorio-current.log` naar `Error`.
