# Testchecklist Stats GUI Integrated 1.1.0

Bijgewerkt op 2026-12-31, Factorio 2.1.28 (Windows, Steam).

- `[x]` = uitgevoerd en geslaagd.
- `[ ]` = nog niet uitgevoerd.

Alle tests zijn gedaan in losse testomgevingen en op kopieën van saves.

## 1. Uitgevoerd

### Netwerkkeuze, automatisch zonder beeld (33 controles; 21 daarvan ook zonder Space Age)

- [x] Kiest het netwerk met het hoogste verbruik en blijft daarbij
- [x] Hoofdnetwerk 30 minuten zonder stroom, met een groot tekort en na herstel: geen wissel
- [x] Hoofdnetwerk 30 minuten stil door gebrek aan grondstoffen: geen wissel
- [x] Storing of korte stroompiek in een ander netwerk: geen wissel
- [x] Blijvend stilgelegd hoofdnetwerk: wissel na ongeveer 4 uur
- [x] Ander netwerk ruim twee keer zo groot: wissel na twee controles
- [x] Automatisch netwerk verdwenen: binnen 11 seconden vervangen
- [x] Handmatig netwerk verdwenen: nooit vervangen, en hersteld als de paal terugkomt
- [x] Netwerk splitsen en samenvoegen, paal toevoegen en weghalen
- [x] Andere force, samengevoegde forces en een verwijderd oppervlak

### Rekentijd (49.401 palen, 99 netwerken, 17.001 chunks)

- [x] Eerste keuze: 29 ms, eenmalig per oppervlak
- [x] Eerste herbeoordeling: 19 ms extra, eenmalig
- [x] Daarna elke 5 minuten: 35 stappen van hooguit 1,8 ms, één per seconde
- [x] Tussen de herbeoordelingen: minder dan 0,01 ms per seconde

### In Factorio, met screenshots of muisbediening

- [x] Quick settings: openen, sluiten, groepen, layout, vergrendeling, Reset layout, netwerk kiezen
- [x] Horizontal en Vertical, Right en Left, en verplaatst naar rechtsonder
- [x] GUI-schaal 100% (1600x900), 125% (1600x900), 150% (1600x900 en 1920x1080) en 200% (2400x1350)
- [x] Te brede groepen lopen door op een volgende rij
- [x] Trein, tussenfilm en een modbalk die door een andere mod wordt leeggemaakt
- [x] Statistieken van een andere mod via de remote interface
- [x] Nauvis, Vulcanus, Gleba zonder stroom, ruimteplatform en Remote view
- [x] Testlab van Editor Extensions verandert de keuze van de echte fabriek niet
- [x] Overstap van 1.0.0, ook op een kopie van een eigen save met 32 andere mods
- [x] Multiplayer: lokale server met één verbonden speler, opnieuw verbinden, geen desync
- [x] Twee spelers tegelijk op verschillende planeten en netwerken, waarvan één nagebootst

### Extra regressietests met de definitieve ZIP

- [x] Alle vijf stroomstatistieken gelijk aan het eigen venster van Factorio: overschot, tekort, ladende accu's, ontladende accu's en zonnepanelen met accu's
- [x] Slepen met de muis, horizontaal en verticaal, en terugschuiven vanaf de schermrand
- [x] Vergrendeld dashboard is niet te verslepen en blijft staan na opslaan en laden
- [x] Reset layout herstelt layout en positie; vergrendeling en statistieken blijven gelijk
- [x] Overstap van de originele Stats GUI 1.7.0, met Single line aan en uit: keuzes behouden, geen resten, ook na opnieuw laden

### Praktijktest

- [x] Eerste praktijktest van de geïnstalleerde versie door de maintainer

## 2. Nog niet getest

- [ ] Multiplayer met twee of meer echte spelers
- [ ] Andere talen dan Engels in beeld
- [ ] Linux en macOS

## 3. Bekende beperkingen

- Het dashboard kan boven een venster van een andere mod liggen dat al openstond.
- De mod rekent met een vaste breedte per modknop. Met brede knoppen van andere mods kan het dashboard de modbalk raken.
- Instellingen die in Quick settings zijn gewijzigd, staan in de save en gelden niet voor nieuwe werelden.
- Een groter netwerk wordt pas na 6 tot 10 minuten het hoofdnetwerk.
- Nieuwe teksten van deze fork zijn alleen in het Engels beschikbaar.
- De breedte van het minimappaneel staat vast in de mod. Controleer die na een grote Factorio-update.

## 4. Bij iedere nieuwe versie

1. Controleer dat het versienummer in `info.json` en `changelog.txt` gelijk is en maar één keer in de changelog staat.
2. Start de losse testomgeving met `tools\mod.ps1 test`.
3. Open de changelog in het modmenu.
4. Controleer Horizontal en Vertical, Quick settings, verplaatsen, tooltips, een trein, een tussenfilm en Remote view.
5. Kies een netwerk, ga naar een andere planeet en terug.
6. Zoek in `factorio-current.log` naar `Error`.
