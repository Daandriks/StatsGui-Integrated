# Testchecklist Stats GUI Integrated 1.2.0

Bijgewerkt op 2027-01-01, Factorio 2.1.28 (Windows, Steam).

- `[x]` = uitgevoerd en geslaagd.
- `[ ]` = nog niet uitgevoerd.

Alle tests zijn gedaan in losse testomgevingen en op kopieën van saves. De tests van 1.1.0 staan in de Git-geschiedenis van dit bestand.

## 1. Uitgevoerd

### Onafhankelijkheid van de panelen

- [x] 12.000 willekeurige acties zonder beeld, met negen groepen op tien nagebootste schermformaten (100 tot 200%): geen ander paneel verschoof
- [x] Verborgen panelen komen op dezelfde plek terug
- [x] Geen overlap zolang er ruimte is; anders blijft de greep van elk paneel (deels) zichtbaar
- [x] Met echte muisacties: slepen, tonen, verbergen, layout, Reset layout, Reset all layouts, vergrendelen
- [x] Reset behoudt de statistieken en de vergrendeling

### Weergave

- [x] Ver- en ontgrendelen verschuift de waarden 0 pixels bij 100%, 125%, 150%, 175% en 200% (80 vergelijkingen, 1920x1080)
- [x] Quick settings heeft in elke categorie dezelfde afmeting, ook met negen groepen
- [x] Quick settings scrolt op 1280x720 met 200% en houdt de scrollpositie na een vinkje
- [x] Lange groepsnamen (Environment, Production, Multiplayer) zijn volledig leesbaar, met en zonder greep
- [x] Quick settings blijft boven een paneel dat eroverheen wordt gesleept

### Gedrag in het spel

- [x] Remote view, ruimteplatform, Vulcanus zonder stroom, en terug: dezelfde plekken
- [x] Tussenfilm: geen panelen, daarna dezelfde plekken
- [x] Trein openen verbergt alleen panelen op hun automatische plek
- [x] Modbalk die door een andere mod wordt leeggemaakt
- [x] Statistieken van een andere mod, ook met wisselende lengte
- [x] Position, Default layout en Show group headers veranderen een zelfgekozen plek niet
- [x] Opslaan en laden
- [x] Multiplayer: lokale server met één verbonden speler, opnieuw verbinden, geen desync

### Overstap

- [x] Dertien situaties uit 1.1.0: elke groep houdt zijn plek; vijf daarvan per pixel vergeleken
- [x] Kopie van een eigen save met versleept dashboard, op vijf schermformaten
- [x] 1.0.0, en de originele Stats GUI 1.7.0 met Single line aan en uit

### Met het releasepakket

- [x] Volledige eigen modlijst (38 mods, met Editor Extensions), ook Remote view en de mapeditor
- [x] Zonder Space Age

- [x] Elektriciteit, met echte muisacties:
  - De vijf waarden komen overeen met het native elektriciteitsvenster: normaal net, tekort, platform en leeglopende accu's
  - Automatische selectie op Nauvis, Vulcanus, Gleba en een ruimteplatform
  - Een handmatig gekozen netwerk blijft per planeet onthouden, ook na verbergen en na opslaan en laden
  - De waarden blijven bijwerken na verplaatsen, een andere layout en Reset layout

### Rekentijd per speler, één keer per seconde

| | 1.1.0 | 1.2.0 |
|---|---|---|
| Twee groepen, niets veranderd | 0,12 ms | 0,15 ms |
| Alleen General, niets veranderd | 0,09 ms | 0,10 ms |
| Eén statistiek aan of uit | 0,24 ms | 0,21 ms |
| Alles opnieuw opbouwen | 0,26 ms | 0,30 ms |

## 2. Nog niet getest

- [ ] Praktijktest door de maintainer
- [ ] Multiplayer met twee of meer echte spelers
- [ ] Andere talen dan Engels in beeld
- [ ] Linux en macOS

## 3. Bekende beperkingen

- Een paneel kan boven een venster van een andere mod liggen dat al openstond.
- Omdat andere panelen nooit opschuiven, kan er een gat ontstaan. *Reset all layouts* sluit dat.
- Op een klein scherm kunnen veel panelen overlappen. Ze blijven te verplaatsen.
- Bij een andere resolutie kunnen twee los versleepte panelen overlappen, als ze aan verschillende schermranden zijn gekoppeld.
- De mod rekent met een vaste breedte per modknop. Met brede knoppen van andere mods kunnen de panelen de modbalk raken.
- Instellingen die in Quick settings zijn gewijzigd, staan in de save en gelden niet voor nieuwe werelden.
- Een groter netwerk wordt pas na 6 tot 10 minuten het hoofdnetwerk.
- Nieuwe teksten van deze fork zijn alleen in het Engels beschikbaar.
- Teruggaan naar 1.1.0 met een save van 1.2.0 wordt niet ondersteund.
- De breedte van het minimappaneel staat vast in de mod. Controleer die na een grote Factorio-update.

## 4. Bij iedere nieuwe versie

1. Controleer dat het versienummer in `info.json` en `changelog.txt` gelijk is en maar één keer in de changelog staat.
2. Start de losse testomgeving met `tools\mod.ps1 test`.
3. Open de changelog in het modmenu.
4. Controleer per groep Horizontal en Vertical, verplaatsen, verbergen en Reset layout. Controleer ook Quick settings, tooltips, een trein, een tussenfilm en Remote view.
5. Kies een netwerk, ga naar een andere planeet en terug.
6. Zoek in `factorio-current.log` naar `Error`.
