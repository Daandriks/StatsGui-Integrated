# Technisch onderzoek Stats GUI Integrated 1.3.0

Fase 1, goedgekeurd op 2027-01-01 met migratieoptie A. Aanvullende metingen staan in [ontwerp-1.3.0.md](ontwerp-1.3.0.md).

Bronnen: de officiële API-documentatie van Factorio 2.1.28 (API-versie 6) en metingen in losse testwerelden: Space Age, de basisgame en een kopie van een eigen save.

## 1. Conclusie

- Alle 100 statistieken zijn te maken met de officiële API. Geen enkele hoeft te vervallen.
- 82 zijn direct te lezen of eenvoudig te berekenen. Van de overige 18 vragen er 8 eigen monitoring (M) en 10 verdeeld aftasten (S).
- 15 punten hebben een beperking of meer dan één mogelijke definitie. Die staan in hoofdstuk 5, met een aanbeveling.
- Het grootste risico is rekentijd. Eén zoekopdracht over een hele planeet kost op een grote fabriek 7 tot 17 ms, van de 16,7 ms die het spel per tick heeft. Zulke zoekopdrachten moeten dus altijd in kleine delen.

## 2. Leeswijzer

**Bereik:** S = speler, N = netwerk, P = bekeken planeet of platform, F = force (team), W = hele wereld.

**Methode**

| Code | Betekenis | Actueel |
|---|---|---|
| D | Direct uit de API | elke seconde |
| B | Berekend uit directe waarden | elke seconde |
| M | Eigen monitoring: de mod houdt zelf iets bij | elke seconde |
| S | Verdeeld aftasten: elke paar ticks een smalle strook van de planeet | zie hoofdstuk 4 |

**Verleden:** zijn gegevens van vóór de installatie beschikbaar? "–" betekent: momentopname, dus niet van toepassing.

**Zeker:** hoog = de waarde van het spel zelf; middel = juist, maar met vertraging of een beperking; schatting = wordt ook zo getoond.

**Werk:** de hoeveelheid bouwwerk: klein, middel of groot.

De rekentijd is verwaarloosbaar (minder dan 0,01 ms), tenzij er iets anders staat.

## 3. Inventarisatie

### 3.1 General (6)

| Statistiek | Bereik | Definitie en API | Methode | Verleden | Zeker | Werk |
|---|---|---|---|---|---|---|
| Playtime | W | Bestaat: `game.ticks_played` | D | ja | hoog | – |
| Time | P | Bestaat: `surface.daytime`, `ticks_per_day` | B | – | hoog | – |
| Position | S | Bestaat: `player.position`; in Remote View de bekeken plek | D | – | hoog | – |
| Current planet | P | `surface.planet` of `surface.platform`, met naam | D | – | hoog | klein |
| Session duration | W | Tijd sinds het laden: `on_singleplayer_init`, `on_multiplayer_init` (5.1) | M | nee | middel | klein |
| Game speed | W | `game.speed`: de ingestelde snelheid, niet de werkelijke UPS (5.2) | D | – | hoog | klein |

### 3.2 Electricity (12)

Alles komt uit één meting die al bestaat: `LuaElectricNetwork.flow_last_tick`. De netwerkkeuze van 1.2.1 blijft gelijk.

| Statistiek | Bereik | Definitie en API | Methode | Verleden | Zeker | Werk |
|---|---|---|---|---|---|---|
| Power consumption | N | Bestaat | D | – | hoog | – |
| Available power | N | Bestaat | D | – | hoog | – |
| Power satisfaction | N | Bestaat | B | – | hoog | – |
| Power utilization | N | Bestaat | B | – | hoog | – |
| Accumulator charge | N | Bestaat | B | – | hoog | – |
| Power reserve | N | `maximum_production` − `total_transfer` | B | – | hoog | klein |
| Estimated battery runtime | N | Opgeslagen energie ÷ netto ontlading, gemiddeld over enkele seconden; "–" als er niet wordt ontladen | M | – | schatting | klein |
| Stored energy | N | `accumulator_energy`, in joule | D | – | hoog | klein |
| Accumulator charging rate | N | `tertiary_demand` × `tertiary_demand_usage` | B | – | hoog | klein |
| Accumulator discharging rate | N | `tertiary_output` × `tertiary_output_usage` | B | – | hoog | klein |
| Solar contribution | N | `solar_output` × `solar_output_usage` ÷ `total_transfer` | B | – | hoog | klein |
| Connected electric networks | N | `#parent_network.sub_networks` (5.3) | D | – | hoog | klein |

### 3.3 Research (11)

| Statistiek | Bereik | Definitie en API | Methode | Verleden | Zeker | Werk |
|---|---|---|---|---|---|---|
| Current research | F | `force.current_research`, met naam en niveau | D | – | hoog | klein |
| Research progress | F | `force.research_progress` | D | – | hoog | klein |
| Research finished | F | Bestaat: geschatte resterende tijd | M | nee | schatting | – |
| Science packs produced per minute | P | `get_flow_count`, kolom input, per type pack en periode | D | ja | hoog | middel |
| Science packs consumed per minute | P | Idem, kolom output | D | ja | hoog | middel |
| Active labs | P | Labs met status `working` of `low_power` | S | – | middel | middel |
| Lab utilization | P | Active labs ÷ alle labs | S | – | middel | klein |
| Research queue | F | `#force.research_queue`; tooltip toont de namen | D | – | hoog | klein |
| Laboratory productivity bonus | F | `laboratory_productivity_bonus` | D | – | hoog | klein |
| Laboratory speed bonus | F | `laboratory_speed_modifier` | D | – | hoog | klein |
| Completed technologies | F | Telling van `technologies`; alleen opnieuw na een onderzoeksevent (0,08 ms) | B | ja | hoog | klein |

De typen science packs komen uit `lab_inputs` van alle labs. Packs van andere mods verschijnen dus vanzelf.

### 3.4 Production (14)

| Statistiek | Bereik | Definitie en API | Methode | Verleden | Zeker | Werk |
|---|---|---|---|---|---|---|
| Item production rate | P | `get_item_production_statistics(surface)`, `get_flow_count` | D | ja | hoog | groot: keuzelijst |
| Item consumption rate | P | Idem, kolom output | D | ja | hoog | klein |
| Net production balance | P | Productie − verbruik; kan negatief zijn | B | ja | hoog | klein |
| Production target | P | Productie tegenover een eigen doel per minuut | B | ja | hoog | middel |
| Fluid production | P | `get_fluid_production_statistics(surface)` | D | ja | hoog | middel |
| Fluid consumption | P | Idem, kolom output | D | ja | hoog | klein |
| Mining productivity bonus | F | `mining_drill_productivity_bonus` | D | – | hoog | klein |
| Active assembling machines | P | Assemblers met status `working` of `low_power`, en het totaal | S | – | middel | middel |
| Machines lacking ingredients | P | Statussen `item_ingredient_shortage`, `fluid_ingredient_shortage`, `no_ingredients` | S | – | middel | klein |
| Machines with full output | P | Status `full_output` | S | – | middel | klein |
| Belt stack size | F | `belt_stack_size_bonus` + 1; zonder Space Age altijd 1 | D | – | hoog | klein |
| Recipe productivity bonus | F | `recipes[x].productivity_bonus`, voor een gekozen recept | D | – | hoog | middel |
| Rockets launched | F | `force.rockets_launched`; met een echte lancering gecontroleerd | D | ja | hoog | klein |
| Rockets launched per hour | F | Eigen telling over het laatste uur (5.4) | M | nee | hoog | klein |

- **Perioden:** 5 seconden, 1 en 10 minuten, 1, 10, 50, 250 en 1000 uur: dezelfde als in het spel.
- **Andere mods:** alle items en vloeistoffen hebben statistieken. Kiezen kan met de native `choose-elem-button`.
- **Kwaliteit:** gemeten: alleen een itemnaam opvragen geeft uitsluitend de kwaliteit normal. De mod moet kwaliteiten zelf optellen. Vloeistoffen hebben geen kwaliteit.

### 3.5 Logistics (17)

| Statistiek | Bereik | Definitie en API | Methode | Verleden | Zeker | Werk |
|---|---|---|---|---|---|---|
| Total logistic robots | N | `all_logistic_robots` | D | – | hoog | groot: netwerkkeuze |
| Available logistic robots | N | `available_logistic_robots` | D | – | hoog | klein |
| Logistic robot utilization | N | 1 − beschikbaar ÷ totaal; opladende robots tellen als bezet | B | – | hoog | klein |
| Total construction robots | N | `all_construction_robots` | D | – | hoog | klein |
| Available construction robots | N | `available_construction_robots` | D | – | hoog | klein |
| Construction robot utilization | N | 1 − beschikbaar ÷ totaal | B | – | hoog | klein |
| Pending construction jobs | P | Ghosts, sloop- en upgradeopdrachten (5.5) | S | – | middel | middel |
| Missing construction items | N | Benodigde items van ghosts − netwerkvoorraad (5.6) | S | – | schatting | groot |
| Tracked item stock | N | `get_item_count`, per item en kwaliteit | D | – | hoog | middel |
| Low stock warning | N | Gekozen items onder hun eigen grens | B | – | hoog | middel |
| Storage utilization | N | Gebruikte ÷ alle vakken in storage chests (5.7) | S | – | middel | middel |
| Trains without path | P | `get_trains`, staat `no_path` | B | – | hoog | klein |
| Trains without fuel | P | Trein met een locomotief zonder brandstof; 0,5 ms bij 300 treinen, elke 5 s | B | – | hoog | klein |
| Total trains | P | `#train_manager.get_trains`, 0,03 ms bij 300 treinen | D | – | hoog | klein |
| Logistic robot speed bonus | F | `worker_robots_speed_modifier` | D | – | hoog | klein |
| Logistic robot cargo bonus | F | `worker_robots_storage_bonus` | D | – | hoog | klein |
| Total logistic networks | P | `force.logistic_networks`, zonder persoonlijke netwerken | B | – | hoog | klein |

**Netwerkkeuze**
- Automatisch: het netwerk met de meeste robots op de bekeken planeet. Alle netwerken opvragen kostte 0,001 ms (in de test twee netwerken), dus een zoekronde zoals bij Electricity is niet nodig.
- Handmatig: een roboport aanwijzen, per planeet onthouden. Bij een naam (`custom_name`) toont de mod die naam.
- Het netwerknummer verandert als netwerken splitsen of samengaan. De mod onthoudt daarom de plek van de roboport, zoals nu bij elektriciteitspalen.

### 3.6 Defense (11)

| Statistiek | Bereik | Definitie en API | Methode | Verleden | Zeker | Werk |
|---|---|---|---|---|---|---|
| Enemy evolution | P | Bestaat in General: `get_evolution_factor(surface)` | D | ja | hoog | – |
| Buildings under attack | S | Meldingen `entity_under_attack` (5.8) | D | – | middel | klein |
| Buildings lost to enemies | P | `on_entity_died` met een vijandelijke dader (5.9) | M | deels | hoog | middel |
| Turrets without ammunition | P | Ammo- en artilleryturrets met status `no_ammo` | S | – | middel | klein |
| Damaged buildings | P | Gebouwen met `get_health_ratio` < 1 (5.10) | S | – | middel | middel |
| Active military alerts | S | `player.get_alerts`: aanval, verlies, geen munitie, turret vuurt | D | – | middel | klein |
| Enemies killed | P | `get_kill_count_statistics`: units, wormen, pentapods en demolishers; zonder bomen en eigen gebouwen | B | ja | hoog | klein |
| Enemies killed per minute | P | Dezelfde telling via `get_flow_count` | B | ja | hoog | klein |
| Enemy nests destroyed | P | Dezelfde telling, type `unit-spawner` | B | ja | hoog | klein |
| Ammunition consumption | P | Itemstatistieken van het type `ammo`; gemeten: turrets tellen mee | B | ja | hoog | klein |
| Artillery range bonus | F | `artillery_range_modifier` | D | – | hoog | klein |

### 3.7 Environment (10)

| Statistiek | Bereik | Definitie en API | Methode | Verleden | Zeker | Werk |
|---|---|---|---|---|---|---|
| Total pollution | P | `get_total_pollution()`, 0,008 ms in de test | D | – | hoog | klein |
| Pollution produced | P | `pollution_statistics`, kolom input, per minuut | B | ja | hoog | klein |
| Pollution absorbed | P | Idem, kolom output | B | ja | hoog | klein |
| Net pollution growth | P | Geproduceerd − geabsorbeerd | B | ja | hoog | klein |
| Pollution absorbed by enemies | P | Kolom output van alleen nesten; in de test gecontroleerd | B | ja | hoog | klein |
| Solar intensity | P | Lichtsterkte × zonne-energie van de planeet (5.11) | B | – | middel | middel |
| Time until sunrise | P | `daytime_parameters.morning` en `ticks_per_day` (5.12) | B | – | hoog | klein |
| Time until sunset | P | `daytime_parameters.dusk` en `ticks_per_day` | B | – | hoog | klein |
| Local pollution | P | Bestaat in General: `get_pollution(position)` | D | – | hoog | – |
| Planet gravity | P | `surface.get_property("gravity")`; werkt ook zonder Space Age | D | – | hoog | klein |

| Planeet | Vervuiling | Zwaartekracht | Zon | Dag |
|---|---|---|---|---|
| Nauvis | pollution | 10 | 100% | 7 min |
| Vulcanus | geen, dus "–" | 40 | 400% | 1,5 min |
| Gleba | spores | 20 | 50% | 10 min |
| Fulgora | geen, dus "–" | 8 | 20% | 3 min |
| Aquilo | geen, dus "–" | 15 | 1% | 20 min |
| Platform | geen, dus "–" | 0 | afhankelijk van de plek | altijd dag |

### 3.8 Player (13)

In Remote View blijven deze waarden over je eigen personage gaan. Gecontroleerd: het personage en het voertuig blijven dan leesbaar. Zonder personage, zoals in de mapeditor, tonen ze "–".

| Statistiek | Bereik | Definitie en API | Methode | Verleden | Zeker | Werk |
|---|---|---|---|---|---|---|
| Personal battery charge | S | `grid.available_in_batteries` ÷ `battery_capacity` | B | – | hoog | klein |
| Personal roboport charge | S | `energy` ÷ `max_energy` van roboports in het harnas | B | – | hoog | klein |
| Personal construction robots | S | Beschikbaar en totaal uit `character.logistic_cell.logistic_network` | D | – | hoog | klein |
| Inventory usage | S | Bezette ÷ alle vakken van de hoofdinventaris | B | – | hoog | klein |
| Free inventory slots | S | `count_empty_stacks()` | D | – | hoog | klein |
| Health | S | `character.health` en `max_health` | D | – | hoog | klein |
| Energy shield | S | `grid.shield` en `max_shield` | D | – | hoog | klein |
| Vehicle speed | S | `physical_vehicle.speed`, in km/u | B | – | hoog | klein |
| Vehicle fuel | S | Brandstof in `burner` van het voertuig; "–" bij elektrische voertuigen | B | – | hoog | klein |
| Deaths | S | Eigen telling met `on_player_died` (5.13) | M | deels | hoog | klein |
| Running speed | S | `character_running_speed`, inclusief exoskeletten en ondergrond | D | – | hoog | klein |
| Distance travelled | S | Eigen optelling van verplaatsingen (5.14) | M | nee | schatting | middel |
| Movement speed bonus | S | Bonus van speler, force en `grid.movement_bonus` | B | – | hoog | klein |

### 3.9 Multiplayer (6)

| Statistiek | Bereik | Definitie en API | Methode | Verleden | Zeker | Werk |
|---|---|---|---|---|---|---|
| Connected players | W | `#game.connected_players` | D | – | hoog | klein |
| Online teammates | F | `#force.connected_players` − 1 | D | – | hoog | klein |
| Player locations | F | `physical_surface` en `physical_position` per teamgenoot (5.15) | D | – | hoog | middel |
| Personal playtime | S | `player.online_time`, alle sessies samen | D | ja | hoog | klein |
| Current session duration | S | Tijd sinds deelname: `on_player_joined_game` | M | nee | hoog | klein |
| Total registered players | W | `#game.players` | D | ja | hoog | klein |

## 4. Prestaties

Testfabriek: bijna 200.000 gebouwen, waaronder 20.000 assemblers, 10.000 ovens, 3.000 labs, 5.000 turrets, 600 roboports en 300 treinen, plus 10.000 ghosts. Gemeten op een i9-13980HX. Een tick duurt bij 60 UPS 16,7 ms.

| Meting | Tijd |
|---|---|
| Alle directe metingen samen, met 120 productiewaarden | 0,15 ms, eenmaal per seconde |
| Eén productiewaarde | 0,0007 ms |
| Aantal van één gebouwtype (`get_entity_count`) | 0,0002 ms, maar voor alle planeten samen |
| Zoeken over de hele planeet, ook zonder resultaat | 7 tot 17 ms |
| Alle gebouwen zoeken | 83 ms |
| Status van 20.000 machines lezen | 4 ms |

Hetzelfde werk in stroken van 32 tegels (67 delen):

| Ronde | Totaal | Gemeten delen | Gemiddeld per tick bij één ronde per |
|---|---|---|---|
| Machines, labs en turrets | 38 ms | 0,3 en 0,5 ms | 15 s: 0,04 ms |
| Ghosts | 29 ms | 0,2 en 0,4 ms | 15 s: 0,03 ms |
| Beschadigde gebouwen | 110 ms | 0,3 en 2,0 ms | 60 s: 0,03 ms |

Van elke ronde zijn twee delen apart gemeten; een drukker deel kan langer duren. Voor beschadigde gebouwen zijn kleinere delen nodig. Een grotere kaart maakt een ronde langer, niet zwaarder per tick.

**Regels voor het ontwerp**
1. Nooit in één keer over een hele planeet zoeken.
2. Alleen meten wat een verbonden speler in een zichtbaar paneel heeft staan. Uitgeschakeld betekent geen berekening.
3. Spelers met dezelfde force en planeet delen één meting.
4. Labs, machines en turrets delen één aftastronde.
5. Tooltips van afgetaste waarden vermelden dat de waarde vertraagd is. Tot de eerste ronde klaar is, staat er "–".

**Omgevingen**

| Omgeving | Gevolg |
|---|---|
| Multiplayer | Alle gebruikte waarden horen bij de gedeelde spelstatus. Het verloop met meerdere echte spelers is nog niet te testen |
| Remote View | Planeetwaarden volgen het bekeken oppervlak, spelerwaarden het personage |
| Mapeditor, Editor Extensions | De editor kan het spel pauzeren; dan staan ook de waarden stil. Player toont "–" |
| Zonder Space Age | Gecontroleerd: planeet, zwaartekracht, vervuiling, statistieken en bonussen werken |

## 5. Beperkingen en keuzes

| Nr. | Statistiek | Beperking | Aanbeveling |
|---|---|---|---|
| 5.1 | Session duration | Singleplayer heeft geen deelname-event. `on_singleplayer_init` kwam in een echt spelvenster direct bij het laden, maar de documentatie zegt "may also be raised". Ander gebruik van `on_load` is niet toegestaan | Zo bouwen. Op een server telt dit vanaf het laden van de server |
| 5.2 | Game speed | Werkelijke UPS is voor mods niet beschikbaar | Ingestelde snelheid tonen, met uitleg in de tooltip |
| 5.3 | Connected electric networks | Twee betekenissen: gekoppeld via schakelaars, of alle losse netwerken op de planeet. Het tweede vraagt aftasten | De eerste: direct en exact |
| 5.4 | Rockets launched per hour | Geen gegevens van vóór de installatie | "–" tot er genoeg gemeten is |
| 5.5 | Pending construction jobs | Het spel geeft geen takenlijst. Reparaties zijn niet te tellen | Telling per planeet, reparaties uitgesloten |
| 5.6 | Missing construction items | Ghosts buiten bereik, overlappende netwerken en gereserveerde items maken dit onzeker | Als schatting tonen, tooltip met de ontbrekende items |
| 5.7 | Storage utilization | Alleen storage chests. 5.900 kisten kosten 8 ms | Verdeeld lezen |
| 5.8 | Buildings under attack, Active military alerts | Meldingen zijn per speler, bleven in de test tientallen seconden staan en ontbreken als de speler ze uitzet. Alle schade volgen is te zwaar in gevechten | Meldingen gebruiken, beperking in de tooltip |
| 5.9 | Buildings lost to enemies | De spelstatistiek heeft een verleden, maar telt ook zelf vernietigde gebouwen mee | Exact tellen vanaf de installatie, oude verliezen niet meerekenen |
| 5.10 | Damaged buildings | Zwaarste statistiek: alle gebouwen moeten worden bekeken | Opnemen, één ronde per minuut of langer |
| 5.11 | Solar intensity | De planeetwaarde geldt niet voor platforms: bij Nauvis gaf een paneel 300%, terwijl het platform 100% meldt | Bij een planeet `solar_power_in_space` gebruiken. Onderweg is het een schatting; dit test ik nog |
| 5.12 | Sunrise, sunset | Sunrise kan het begin of het einde van de schemering zijn | Sunrise: het wordt lichter. Sunset: het wordt donkerder. Platforms "–" |
| 5.13 | Deaths | Per speler pas vanaf de installatie. Het spel kent alleen een totaal per force en planeet | Per speler tellen |
| 5.14 | Distance travelled | Steekproeven van de positie; bochten worden iets afgesneden | Vanaf de installatie, als schatting. Wisselen van planeet telt niet mee |
| 5.15 | Player locations | Past niet in één waarde en kan panelen laten verspringen | Waarde: aantal planeten met teamgenoten; lijst in de tooltip. Een zichtbare lijst is een nieuwe weergave voor fase 3 |

**Kosten van gekozen producten en voorraden:** deze keuzes passen niet in de instellingen van Factorio, die geen lijsten kennen. De mod bewaart ze per speler in de save en biedt ze alleen in Quick settings aan. Ze gelden dus niet automatisch in een nieuwe wereld.

## 6. Migratievoorstel bestaande statistieken

Research finished, Evolution en Pollution staan nu in General. Nieuwe categorieën staan standaard uit. Alleen verplaatsen zou ze dus laten verdwijnen.

| Optie | Voordeel | Nadeel |
|---|---|---|
| **A. In beide categorieën aanbieden (aanbevolen)** | Geen enkel dashboard verandert en elke instelling blijft gelden. Nieuwe gebruikers houden een bruikbare General | Drie statistieken staan op twee plekken in Quick settings |
| B. Verplaatsen en de nieuwe categorie aanzetten waar nodig | Elke statistiek staat op één plek | Bestaande spelers krijgen tot drie extra panelen |
| C. Bestaande saves houden General, nieuwe saves krijgen de nieuwe indeling | Bestaande dashboards blijven gelijk en nieuwe saves zijn schoon | Twee varianten om te onderhouden. Nieuwe spelers zien Evolution en Research finished pas na inschakelen |

Uitwerking van A:
- De drie bestaande instellingen blijven bij General horen, met dezelfde naam, waarde en standaardwaarde.
- Research, Defense en Environment krijgen eigen, nieuwe instellingen voor dezelfde waarden, standaard uit.
- Beide plekken gebruiken dezelfde meting, dus er is geen extra rekentijd.
- Bestaande saves hoeven voor deze drie niet te worden omgezet.

## 7. Aandachtspunten voor fase 2

- Honderd statistieken geven ongeveer 140 zichtbare regels in de instellingen van Factorio. Dat werkt, maar Quick settings wordt de belangrijkste plek.
- Lange lijsten kunnen een paneel te breed maken. De vaste breedte per statistiek uit 1.2.1 blijft nodig.
- Kleuren alleen bij waarschuwingen, zoals een lage voorraad, turrets zonder munitie of treinen zonder pad.
- Statistieken van andere mods blijven via de bestaande remote interface in General staan.
- `ROADMAP.md` werk ik bij na goedkeuring van deze inventarisatie.

## 8. Nog niet gecontroleerd

- Zonnesterkte van een platform dat onderweg is.
- Meerdere echte spelers tegelijk.
- Ontlaadsnelheid en resterende accutijd bij een netwerk dat echt ontlaadt; alleen opladen is nagerekend.
- Rekentijd op een echte megabase; de testfabriek is kunstmatig en draaide zonder productie.
- De snelheid in km/u tegenover de weergave van het spel, voor auto's, spidertrons en treinen.
