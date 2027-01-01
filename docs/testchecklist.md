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

### Opslaan en multiplayer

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

- [ ] Nieuwe keuzelijsten en knoppen met echte muisklikken
- [ ] Multiplayer met twee of meer spelers tegelijk, ook op verschillende planeten
- [ ] Andere talen dan Engels in beeld
- [ ] Linux en macOS

## 3. Bekende beperkingen

- Niet alle 103 statistieken passen tegelijk verticaal op een scherm. Dan overlappen panelen.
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
