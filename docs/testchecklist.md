# Testchecklist Stats GUI Integrated 1.0.0

Bijgewerkt op 2026-12-30, Factorio 2.1.28 (Windows, Steam).

- `[x]` = uitgevoerd en geslaagd.
- `[ ]` = nog niet uitgevoerd.

## 1. Uitgevoerd

### Automatisch, zonder beeld

18 controles, elk in drie omgevingen: met vier andere mods, zonder andere mods en met Space Age (54 van 54 geslaagd).

- [x] Standaardinstellingen: Right, Horizontal, beide "Adjust"-opties uit
- [x] Alle vier de combinaties van Position en Layout
- [x] Eén statistiek uit, alle statistieken uit en alle zes aan
- [x] Links-horizontaal: statistieken vooraan, volgorde van andere modknoppen gelijk
- [x] Een andere mod bouwt zijn knoppen of de hele balk opnieuw op (hele balk: alleen zonder de vier andere mods)
- [x] Ruimte voor de FPS/UPS-indicator en de klok
- [x] Statistiek van een andere mod via de remote interface
- [x] Rechterpaneel verdwijnt bij een geopend treinvenster en komt terug
- [x] Verborgen tijdens een tussenfilm en daarna terug
- [x] Remote view

### In Factorio, met screenshots of muisbediening

- [x] Vier combinaties op GUI-schaal 100% (1600x900), 125% (1600x900 en 1280x720) en 200% (2400x1350)
- [x] Vier combinaties in volledig scherm op 2560x1600
- [x] Alle zes statistieken tegelijk, links en rechts
- [x] Modmenu: de nieuwe afbeelding is zichtbaar en de changelog opent zonder fout
- [x] "Show playtime in days" (met een kunstmatig verkorte dag)
- [x] FPS/UPS-indicator en klok zichtbaar boven het paneel, op 100%
- [x] Tooltips links en rechts
- [x] Klikken naast het rechterpaneel; een modknop reageert op een klik
- [x] Multiplayer: lokale server met één speler, zonder fouten of desync
- [x] Overstap van de originele mod met "Single line" uit: wordt Vertical en blijft dat na opnieuw laden
- [x] Kopie van een bestaande save met alle eigen mods (600 ticks, zonder beeld)

### Space Age, in een losse testwereld

De speler is met een script verplaatst, niet door zelf te reizen.

- [x] Nauvis, Vulcanus, Fulgora, Gleba en Aquilo: paneel staat goed, de evolutie wordt per planeet getoond
- [x] Ruimteplatform, via Remote view en aan boord
- [x] Terug naar Nauvis

### Installatiescript

- [x] Installeren, opnieuw installeren en verwijderen op een kopie van de modmap
- [x] Back-up gelijk aan de originele bestanden

## 2. Optioneel, tijdens gewoon spelen

Niet apart uitgevoerd. Deze punten hoeven niet bewust getest te worden; let er alleen op of iets opvalt.

- [ ] Vensters van andere mods blijven bruikbaar bij Right
- [ ] De waarden kloppen en veranderen mee tijdens normaal spelen
- [ ] Instellingen blijven behouden na opslaan, afsluiten en opnieuw laden

## 3. Nog niet getest

- [ ] Multiplayer met twee of meer spelers met verschillende instellingen
- [ ] Een speler die later aansluit of opnieuw verbindt
- [ ] Andere talen dan Engels in beeld
- [ ] Linux en macOS

## 4. Bekende beperkingen

- Het rechterpaneel kan boven een venster van een andere mod liggen dat al openstond.
- Op een klein scherm kan het rechterpaneel een lange modbalk links raken. In Remote view is daar minder ruimte, omdat Factorio er een lijst met planeten naast zet.
- Na het opnieuw opbouwen van de modbalk door een andere mod kan de volgorde maximaal een seconde afwijken.
- Position, Layout en hun toelichting zijn alleen in het Engels beschikbaar.
- De breedte van het minimappaneel staat vast in de mod. Controleer die na een grote Factorio-update.

## 5. Bij iedere nieuwe versie

1. Controleer dat het versienummer in `info.json` en `changelog.txt` gelijk is en maar één keer in de changelog staat.
2. Start de losse testomgeving met `tools\mod.ps1 test`.
3. Open de changelog in het modmenu.
4. Controleer de vier combinaties, tooltips, een trein, een tussenfilm en Remote view.
5. Zoek in `factorio-current.log` naar `Error`.
