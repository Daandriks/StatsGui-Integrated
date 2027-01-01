# Ontwerp Stats GUI Integrated 1.2.1

Stand 2027-01-01: goedgekeurd en gebouwd op branch `release-1.2.1`. Nog niet geïnstalleerd of gepubliceerd. Maten zijn in GUI-eenheden (pixels bij 100%).

## 1. Haalbaarheid

Alle vier de posities zijn haalbaar. Factorio geeft de afmetingen van zijn interface niet door; de mod berekent ze uit `LuaPlayer.game_view_settings`, `get_pins()` en de knoppen in de modbalk.

| Onderdeel rechts | Hoogte |
|---|---|
| Rand | 7 |
| Onderzoeksbalk | 48 |
| Zijmenu (twee rijen) | 88 |
| Minimap | 248 |
| Pins | 8 + 28 per pin, maximaal 10 zichtbaar |
| Add tag / Add ping (Remote view) | 36 |
| Titelbalk Remote view | 40 |

Gemeten bij 100% en 125%. Normaal begint Right side dus op 391.

## 2. Posities

| Positie | Begint | Volgende paneel | Vol |
|---|---|---|---|
| Top left | rechts van de modbalk | rechts ernaast | volgende rij |
| Top right | links van de minimap | links ernaast | volgende rij |
| Left side | onder de modbalk, linkerrand | eronder | volgende kolom rechts |
| Right side | onder het minimapblok, rechterrand | eronder | volgende kolom links |

- De richting hangt alleen af van de positie, niet van de layout van het paneel.
- Panelen sluiten direct aan, in de volgorde van `groups.lua`.
- De quickbar blijft vrij zolang er andere ruimte is.
- Past een paneel niet onder de minimap of modbalk, dan komt het ernaast. Pas zonder enige vrije ruimte overlappen panelen elkaar.
- Right side schuift mee met pins, de minimap en Remote view.

## 3. Wanneer panelen verschuiven

Goedgekeurd 2027-01-01.

- Alleen automatisch geplaatste panelen sluiten opnieuw aan. Een versleept paneel blijft staan tot een reset.
- Aanleiding is een gebruikersactie op de indeling: Default position, Default layout, zichtbaarheid, geselecteerde statistieken of Reset all layouts. Slepen en Reset layout van één paneel verplaatsen geen ander paneel.
- Een andere waarde, een ontbrekende waarde of een andere tekst op een knop in de modbalk verschuift nooit een paneel. De breedte van de modbalk wordt alleen opnieuw bepaald als een knop verschijnt of verdwijnt, of bij een gebruikersactie op de indeling.
- Ook de interface kan verplaatsing nodig maken: pins, minimap of zijmenu tonen of verbergen, Remote view, een ander schermformaat of een knop erbij in de modbalk. Anders zouden panelen die onderdelen bedekken.

## 4. Instellingen en reset

- Per categorie: `statsgui-panel-position-<groep>` en `statsgui-panel-layout-<groep>`, automatisch voor elke groep in `groups.lua`. Standaard Top right en Horizontal.
- Reset layout en Reset all layouts wissen alleen de versleepte plek. Instellingen, statistieken, zichtbaarheid en vergrendeling blijven gelijk.
- De oude instellingen blijven verborgen bestaan. Per bestaande save worden ze één keer overgezet: Right wordt Top right, Left wordt Left side, `default` wordt de oude algemene layout.
- Tijdens het overzetten geen updates uitvoeren: elke gewijzigde instelling geeft direct een event.

## 5. Statistieken zonder waarde

- Een ingeschakelde statistiek houdt altijd haar plek en toont "–". Een echte 0 blijft 0.
- Electricity zonder netwerk: alle statistieken "–", uitleg in de tooltip. Een gekozen netwerk dat niet meer bestaat: rode "–".
- Pollution toont "–" op oppervlakken zonder vervuiling.

## 6. Gebouwinfo onder de minimap

Met de echte muis bevestigd: Right side-panelen liggen vóór de native gebouwinfo en bedekken die. Een paneel erachter leggen kan niet met de API. De instelling "Entity tooltip on the side" is voor mods niet uitleesbaar.

- **A, tijdelijk verbergen (gekozen):** automatische panelen in de infokolom verdwijnen zolang een gebouw is aangewezen en komen direct op dezelfde plek terug (`on_selected_entity_changed`, `show_entity_tooltip`).
- **B, infokolom vrijhouden:** Right side begint 256 eenheden links van de rand. Panelen blijven zichtbaar, maar staan niet meer onder de minimap en bedekken meer van de wereld.
- **C, niets doen:** de speler zet de Factorio-instelling zelf uit, waarna de info bij de cursor verschijnt.

Gekozen 2027-01-01: A, met de algemene instelling **Hide right-side panels on entity hover** (`statsgui-hide-panels-on-entity-hover`, standaard aan).

- Alleen automatische panelen op Right side die in de infokolom staan, verdwijnen. Op een klein scherm kan een paneel daarnaast staan; dat blijft zichtbaar.
- De panelen komen 20 tot 30 ticks na het aanwijzen terug. Zo knipperen ze niet als de muis van gebouw naar gebouw gaat.
- Het venster en de plek blijven bestaan; alleen de zichtbaarheid wisselt.

## 7. Testresultaten van het prototype

- 5.736 willekeurige acties met negen categorieën op negen schermformaten (75 tot 200%): geen overlap zolang er ruimte is, geen ander paneel verschoven bij slepen of Reset layout, geen instelling gewijzigd door een reset.
- Echte muisklikken: keuzelijst en schakelaar werken voor beide categorieën.
- Remote view: negen situaties met en zonder de lijst met planeten en platforms. De lijst verschijnt bij meer dan één vrijgespeelde ruimtelocatie, bij vrijgespeelde of bestaande platforms, of bij een ander zichtbaar oppervlak.
- Echte beelden bij 100%, 125% en 200%.
- Save uit 1.2.0 met Left, Vertical, een afwijkende layout en een versleept paneel: alles behouden. Een automatisch paneel links schuift 6 eenheden omhoog.

## 8. Afwijkingen van het prototype

- Geopende trein: niet alleen Top right, maar ook Top left en Left side verdwijnen tijdelijk. Ze stonden voor het treinvenster. Right side blijft zichtbaar.
- Quick settings is 40 eenheden breder, zodat de naam van de nieuwe instelling past.

## 9. Beperkingen

- De breedte van tekstknoppen van andere mods in de modbalk is een schatting.
- Instellingen worden per save overgezet; een nieuwe wereld begint met Top right en Horizontal.
- Een automatisch paneel links uit 1.2.0 of 1.1.0 schuift 6 eenheden omhoog, tegen de modbalk aan.
