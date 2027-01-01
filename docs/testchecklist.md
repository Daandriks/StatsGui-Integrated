# Testchecklist Stats GUI Integrated 1.2.1

Bijgewerkt op 2027-01-01, Factorio 2.1.28 (Windows, Steam).

- `[x]` = uitgevoerd en geslaagd.
- `[ ]` = nog niet uitgevoerd.

Alle tests zijn gedaan in losse testomgevingen en op kopieën van saves. De tests van oudere versies staan in de Git-geschiedenis van dit bestand.

## 1. Uitgevoerd

### Plaatsing

- [x] 11.472 willekeurige acties zonder beeld, met negen groepen op negen schermformaten (75 tot 200%), deels met pins en Remote view:
  - geen overlap met elkaar of met de interface zolang er ruimte is, en niets buiten beeld
  - slepen en Reset layout verplaatsen geen ander paneel
  - een wijziging van positie, layout of zichtbaarheid verplaatst geen versleept paneel
  - een reset wijzigt geen instelling
- [x] Vier standaardposities in beeld op 1920x1080 (100%), 2560x1440 (125%) en 3840x2160 (200%)
- [x] Pins erbij en eraf: Right side schuift mee, links niets
- [x] Ver- en ontgrendelen verplaatst niets

### Statistieken zonder waarde

- [x] Zonder netwerk: vijf keer "–", zelfde plek en afmeting
- [x] Paal zonder verbruik: een echte 0
- [x] Gekozen netwerk verdwenen: rode "–"; automatisch: gewone "–"
- [x] Pollution op Aquilo: "–"
- [x] Statistiek van een andere mod die steeds verschijnt en verdwijnt: geen verschuiving

### Gebouwinfo onder de minimap

- [x] Echte muis: panelen verdwijnen bij het aanwijzen en komen op exact dezelfde plek terug
- [x] Echte muis over zes gebouwen met lege grond ertussen: geen knippering, niets opnieuw opgebouwd
- [x] Instelling uit: panelen blijven zichtbaar
- [x] Versleepte panelen en de andere drie posities blijven zichtbaar
- [x] Instelling wijzigen of het dashboard opnieuw tonen tijdens het aanwijzen

### Bediening met echte muisklikken

- [x] Keuzelijst Default position, schakelaar Default layout, Reset layout, de nieuwe instelling en haar tooltip, slepen

### Gedrag in het spel

- [x] Remote view heen en terug: dezelfde plekken
- [x] Trein geopend: alleen panelen op Right side en versleepte panelen blijven zichtbaar
- [x] Tussenfilm: geen panelen, daarna dezelfde plekken
- [x] Multiplayer: lokale server met één verbonden speler, opnieuw verbinden, geen desync
- [x] Met de eigen modlijst, en met alleen flib zonder Space Age

### Overstap

- [x] 1.2.0 met Left, Vertical, een afwijkende layout, ontgrendeld en een versleept paneel: alles behouden
- [x] Dertien situaties uit 1.1.0: zelfde plek als bij de overstap naar 1.2.0 (links 6 eenheden hoger)
- [x] Kopie van een eigen save met versleept dashboard
- [x] 1.0.0, en de originele Stats GUI 1.7.0 met Single line aan en uit

### Rekentijd per speler, één keer per seconde

| | 1.2.0 | 1.2.1 |
|---|---|---|
| Twee groepen, niets veranderd | 0,15 ms | 0,17 ms |
| Alleen General, niets veranderd | 0,10 ms | 0,12 ms |
| Eén statistiek aan of uit | 0,20 ms | 0,22 ms |
| Alles opnieuw opbouwen | 0,29 ms | 0,32 ms |

### Praktijk

- [x] Praktijktest door de maintainer in de eigen Factorio, met een eigen save en de volledige modlijst

## 2. Nog niet getest

- [ ] Multiplayer met twee of meer echte spelers
- [ ] Andere talen dan Engels in beeld
- [ ] Linux en macOS

## 3. Bekende beperkingen

- Een paneel kan boven een venster van een andere mod liggen dat al openstond.
- Na slepen kan er een gat ontstaan. *Reset all layouts* of een andere wijziging van de indeling sluit dat.
- Op een klein scherm kunnen veel panelen overlappen. Ze blijven te verplaatsen.
- Bij een andere resolutie kunnen twee los versleepte panelen overlappen, als ze aan verschillende schermranden zijn gekoppeld.
- Een versleept paneel kan de gebouwinfo bedekken.
- De breedte van modknoppen met tekst is een schatting.
- Instellingen die in Quick settings zijn gewijzigd of uit 1.2.0 zijn overgezet, staan in de save en gelden niet voor nieuwe werelden.
- Een groter netwerk wordt pas na 6 tot 10 minuten het hoofdnetwerk.
- Nieuwe teksten van deze fork zijn alleen in het Engels beschikbaar.
- Teruggaan naar een oudere versie met een save van 1.2.1 wordt niet ondersteund.
- De maten van de Factorio-interface staan vast in de mod. Controleer die na een grote Factorio-update.

## 4. Bij iedere nieuwe versie

1. Controleer dat het versienummer in `info.json` en `changelog.txt` gelijk is en maar één keer in de changelog staat.
2. Start de losse testomgeving met `tools\mod.ps1 test`.
3. Open de changelog in het modmenu.
4. Controleer per groep de vier standaardposities, Horizontal en Vertical, verplaatsen, verbergen en Reset layout. Controleer ook Quick settings, tooltips, een trein, een tussenfilm, Remote view en pins. Wijs met Right side een gebouw aan.
5. Kies een netwerk, ga naar een andere planeet en terug.
6. Zoek in `factorio-current.log` naar `Error`.
