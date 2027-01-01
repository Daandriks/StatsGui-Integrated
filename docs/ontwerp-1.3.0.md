# Technisch ontwerp Stats GUI Integrated 1.3.0

Fase 2, stand 2027-01-01. Goedgekeurd met verduidelijkingen op 2027-01-01; die zijn hieronder verwerkt. Er is geen productiecode gewijzigd. Dit ontwerp bouwt voort op [onderzoek-1.3.0.md](onderzoek-1.3.0.md).

## 1. Vastgestelde keuzes

Goedgekeurd op 2027-01-01:

- Alle negen categorieën en 100 statistieken komen in versie 1.3.0.
- Migratieoptie A: Research finished, Evolution en Pollution blijven in General en staan ook in Research, Defense en Environment.
- Bestaande dashboards en instellingen veranderen niet. Alles wat nieuw is, staat standaard uit.
- De plaatsing en vormgeving van 1.2.1 blijven gelijk.

## 2. Nieuwe metingen in fase 2

| Vraag | Uitkomst | Gevolg |
|---|---|---|
| Zonnesterkte op een platform onderweg | Loopt recht evenredig van de ene naar de andere planeet. Halverwege Nauvis (300%) en Vulcanus (600%) is het 450% | Solar intensity is exact, ook onderweg. Geen schatting meer |
| Ontlaadsnelheid van accu's | 1,2 MW volgens de API, 1,2 MW volgens de werkelijke daling | Exact |
| Zoeken in blokken | Gebouwen op een blokgrens komen twee keer terug, tot 6% te veel | Elk gebouw telt alleen in het blok waarin zijn middelpunt ligt. Daarmee klopten alle aantallen precies |
| Kleinere blokken | De hele ronde duurt even lang, de zwaarste stap wordt korter | Blokgrootte per meting, zie hoofdstuk 5 |
| Verloren gebouwen tellen | Het event is te filteren: dode vijanden, nesten en bomen roepen de mod niet aan | Tellen kost niets zolang er geen gebouw verloren gaat |

## 3. Opbouw

`groups.lua` blijft de enige lijst waaruit instellingen, panelen en Quick settings ontstaan. Een statistiek krijgt daar extra eigenschappen:

| Eigenschap | Betekenis |
|---|---|
| `value` | Welke berekening wordt gebruikt. Zo delen twee statistieken één meting |
| `scope` | Speler, netwerk, planeet, force of wereld |
| `rate` | Hoe vaak de waarde wordt bijgewerkt |
| `scan` | Welke aftastronde nodig is |
| `mark` | Schatting, vertraagd of geteld sinds een moment |
| `selection` | Welke keuzelijst erbij hoort, bijvoorbeeld producten |

Nieuwe en gewijzigde bestanden:

| Bestand | Taak |
|---|---|
| `scripts/stats/<categorie>.lua` | De berekeningen, één bestand per categorie. Vervangt het ene `stats.lua` |
| `scripts/metrics.lua` | Bepaalt welke waarden nodig en aan de beurt zijn, en deelt ze tussen spelers |
| `scripts/scan.lua` | Tast planeten in blokken af |
| `scripts/counters.lua` | Houdt tellingen en tijdstippen bij |
| `scripts/logistic-network.lua` | Automatische en handmatige keuze van het logistieke netwerk |
| `scripts/selections.lua` | Gekozen producten, doelen en voorraadgrenzen |
| `scripts/dashboard.lua`, `quick-settings.lua`, `control.lua` | Kleine uitbreidingen |
| `scripts/panel-layout.lua` | Breedte en kolommen van verticale panelen, als de keuzes hieronder worden goedgekeurd |

De waarden in tussenopslag staan in de save. Dat is nodig voor multiplayer: bij iedere speler moet de mod precies hetzelfde doen.

## 4. Uitgeschakeld is niet meten

Bij elke wijziging van een instelling bepaalt de mod per verbonden speler welke statistieken nodig zijn. Een statistiek is alleen nodig als het dashboard, de categorie én de statistiek aanstaan. Al het andere wordt overgeslagen.

Twee punten in 1.2.1 voldoen hier nog niet aan, en die pas ik aan:
- Research finished meet nu elke seconde voor alle forces, ook als de statistiek uitstaat.
- Evolution en Pollution controleren zelf de instelling van General. Daardoor zouden ze in een tweede categorie leeg blijven.

**Tellingen (goedgekeurd).** Deaths, Buildings lost, Rockets per hour en de sessietijd hebben alleen waarde als de mod ook telt terwijl ze uitstaan. Je vroeg om geen onnodige gegevensverzameling en ook om waarden vanaf de installatie. Mijn voorstel:

| Gegeven | Wanneer tellen | Reden |
|---|---|---|
| Deaths, Buildings lost, Rockets, sessietijd | Altijd, vanaf de installatie | De mod reageert alleen op een zeldzame gebeurtenis. Er is geen terugkerend werk |
| Distance travelled | Altijd, vanaf de installatie | Factorio meldt zelf wanneer een speler van tegel wisselt (0,0006 ms per melding). Stilstaan kost niets en er is geen periodieke meting |

## 5. Updatefrequentie en voorrang

| Groep | Ritme | Waarvoor |
|---|---|---|
| **W** | 1 seconde, als eerste | Waarschuwingen |
| **1** | 1 seconde | Waarden die zichtbaar bewegen |
| **5** | 5 seconden | Productie, voorraad, vervuiling en treinen |
| **30** | 30 seconden | Bonussen en vaste eigenschappen |
| **R** | Per aftastronde | Tellingen over een hele planeet |

- Een wijziging van planeet, netwerk of instelling geeft direct een nieuwe waarde, zonder op het ritme te wachten. Alleen een aftastronde moet eerst klaar zijn; tot dan staat er "–".
- De groepen 5 en 30 worden over verschillende seconden verdeeld, zodat niet alles tegelijk gebeurt.
- Panelen worden nog steeds hooguit eenmaal per seconde bijgewerkt, en alleen waar een waarde verandert.

**Aftastronden.** Per tick wordt hooguit één blok gelezen. De lijst hieronder is ook de volgorde van voorrang:

| Ronde | Streeftijd | Hele ronde in de testfabriek | Gemiddeld per tick |
|---|---|---|---|
| 1. Turrets zonder munitie | 10 s | 21 ms | 0,03 ms |
| 2. Machines en labs | 20 s | 41 ms | 0,03 ms |
| 3. Ghosts, sloop en upgrades | 20 s | ongeveer 55 ms | 0,05 ms |
| 4. Opslagkisten | 60 s | 28 ms | 0,01 ms |
| 5. Beschadigde gebouwen | 60 s | 150 ms | 0,04 ms |

Met alles aan is dat ongeveer 0,16 ms van de 16,7 ms per tick. Het doel is hooguit 0,7 ms voor het zwaarste blok. Voor beschadigde gebouwen is dat nog niet gehaald: het volste blok kostte 1,5 tot 2,5 ms. Daar verkleint de mod een vol blok vanzelf in de volgende ronde. In fase 5 meet ik of het doel klopt.

**Uitkomst van fase 4 en 5.** Labs en ontbrekende bouwmaterialen hebben elk een eigen ronde, dus er zijn zeven rondes. De blokken zijn vierkant. Een blok met veel andere gebouwen wordt ook gesplitst. De metingen staan in [testchecklist.md](testchecklist.md).

Op een grotere kaart, of als spelers verschillende planeten bekijken, duurt een ronde langer. De belasting per tick blijft gelijk. De tooltip noemt de werkelijke duur van de laatste ronde.

## 6. Alle statistieken

Bereik: **S** speler, **N** netwerk, **P** bekeken planeet of platform, **F** force, **W** wereld.
Tooltip: **schatting**, **vertraagd** of **vanaf installatie**. Leeg betekent een gewone, actuele waarde.

### General

| Statistiek | Bereik | Ritme | Tooltip |
|---|---|---|---|
| Research finished | F | 1 | schatting |
| Position | S | 1 | |
| Evolution | P | 5 | |
| Pollution | P | 1 | |
| Playtime | W | 1 | |
| Time | P | 1 | |
| Current planet | P | 1 | |
| Session duration | W | 1 | uitleg, zie 9.1 |
| Game speed | W | 5 | uitleg, zie 9.2 |

De eerste zes bestaan al en houden hun instelling.

### Electricity

| Statistiek | Bereik | Ritme | Tooltip |
|---|---|---|---|
| Power consumption, Available power, Power utilization, Accumulator charge (bestaand) | N | 1 | |
| Power satisfaction (bestaand) | N | W | |
| Power reserve | N | 1 | |
| Estimated battery runtime | N | 1 | schatting |
| Stored energy | N | 1 | |
| Accumulator charging rate | N | 1 | |
| Accumulator discharging rate | N | 1 | |
| Solar contribution | N | 1 | |
| Connected electric networks | N | 5 | uitleg, zie 9.3 |

### Research

| Statistiek | Bereik | Ritme | Tooltip |
|---|---|---|---|
| Current research | F | 1 | |
| Research progress | F | 1 | |
| Research finished (ook in General) | F | 1 | schatting |
| Science packs produced per minute | P | 5 | |
| Science packs consumed per minute | P | 5 | |
| Active labs | P | R | vertraagd |
| Lab utilization | P | R | vertraagd |
| Research queue | F | 5 | |
| Laboratory productivity bonus | F | 30 | |
| Laboratory speed bonus | F | 30 | |
| Completed technologies | F | na een onderzoek | |

### Production

| Statistiek | Bereik | Ritme | Tooltip |
|---|---|---|---|
| Item production rate | P | 5 | |
| Item consumption rate | P | 5 | |
| Net production balance | P | 5 | |
| Production target | P | 5 | |
| Fluid production | P | 5 | |
| Fluid consumption | P | 5 | |
| Mining productivity bonus | F | 30 | |
| Active assembling machines | P | R | vertraagd |
| Machines lacking ingredients | P | R | vertraagd |
| Machines with full output | P | R | vertraagd |
| Belt stack size | F | 30 | |
| Recipe productivity bonus | F | 30 | |
| Rockets launched | F | 5 | |
| Rockets launched per hour | F | 5 | vanaf installatie |

### Logistics

| Statistiek | Bereik | Ritme | Tooltip |
|---|---|---|---|
| Total logistic robots | N | 5 | |
| Available logistic robots | N | 1 | |
| Logistic robot utilization | N | 1 | |
| Total construction robots | N | 5 | |
| Available construction robots | N | 1 | |
| Construction robot utilization | N | 1 | |
| Pending construction jobs | P | R | vertraagd |
| Missing construction items | N | R | schatting, vertraagd |
| Tracked item stock | N | 5 | |
| Low stock warning | N | W | |
| Storage utilization | N | R | vertraagd |
| Trains without path | P | W, per 5 s | |
| Trains without fuel | P | W, per 5 s | |
| Total trains | P | 5 | |
| Logistic robot speed bonus | F | 30 | |
| Logistic robot cargo bonus | F | 30 | |
| Total logistic networks | P | 5 | |

### Defense

| Statistiek | Bereik | Ritme | Tooltip |
|---|---|---|---|
| Enemy evolution (ook in General) | P | 5 | |
| Buildings under attack | P, per speler | W | uitleg, zie 9.8 |
| Buildings lost to enemies | P | 1 | vanaf installatie |
| Turrets without ammunition | P | R, als eerste | vertraagd |
| Damaged buildings | P | R | vertraagd |
| Active military alerts | P, per speler | W | uitleg, zie 9.8 |
| Enemies killed | P | 5 | |
| Enemies killed per minute | P | 5 | |
| Enemy nests destroyed | P | 5 | |
| Ammunition consumption | P | 5 | |
| Artillery range bonus | F | 30 | |

### Environment

| Statistiek | Bereik | Ritme | Tooltip |
|---|---|---|---|
| Total pollution | P | 5 | |
| Pollution produced | P | 5 | |
| Pollution absorbed | P | 5 | |
| Net pollution growth | P | 5 | |
| Pollution absorbed by enemies | P | 5 | |
| Solar intensity | P | 1 | |
| Time until sunrise | P | 1 | |
| Time until sunset | P | 1 | |
| Local pollution (ook in General) | P | 1 | |
| Planet gravity | P | 30 | |

### Player

| Statistiek | Bereik | Ritme | Tooltip |
|---|---|---|---|
| Personal battery charge | S | 1 | |
| Personal roboport charge | S | 1 | |
| Personal construction robots | S | 1 | |
| Inventory usage | S | 1 | |
| Free inventory slots | S | 1 | |
| Health | S | W | |
| Energy shield | S | W | |
| Vehicle speed | S | 1 | |
| Vehicle fuel | S | 1 | |
| Deaths | S | 1 | vanaf installatie |
| Running speed | S | 1 | |
| Distance travelled | S | 1 | schatting, vanaf installatie |
| Movement speed bonus | S | 5 | |

### Multiplayer

| Statistiek | Bereik | Ritme | Tooltip |
|---|---|---|---|
| Connected players | W | 1 | |
| Online teammates | F | 1 | |
| Player locations | F | 5 | uitleg, zie 9.15 |
| Personal playtime | S | 1 | |
| Current session duration | S | 1 | |
| Total registered players | W | 5 | |

## 7. Tooltips

Elke statistiek krijgt dezelfde opbouw, ook de bestaande. Alleen regels die van toepassing zijn, verschijnen:

1. naam
2. definitie en eenheid
3. bereik, met de naam van de planeet of het netwerk
4. meetperiode, bij waarden per minuut
5. bijzonderheid

Voorbeeld:

```text
Turrets without ammunition
Ammo and artillery turrets that have no ammunition.
Scope: planet (Nauvis), your team
Delayed: counted in steps, the last round took 10 seconds.
```

| Bijzonderheid | Tekst |
|---|---|
| Schatting | Estimate: the real value can be different. |
| Vertraagd | Delayed: counted in steps, the last round took … seconds. |
| Vanaf installatie | Counted since version 1.3.0 was added to this save. |

In Quick settings krijgt elke statistiek dezelfde uitleg als tooltip, met het bekende info-icoon. Nieuwe teksten komen alleen in het Engels, net als in 1.2.0 en 1.2.1. Bestaande vertalingen blijven.

## 8. Producten, voorraden en netwerk kiezen

**Producten (Production).** Eén lijst met items en één met vloeistoffen, elk met een eigen meetperiode. Item production rate, Item consumption rate, Net production balance en Production target gebruiken dezelfde itemlijst.
- Kiezen gaat met de native keuzeknop van Factorio, inclusief kwaliteit en items van andere mods.
- Kwaliteit is één kwaliteit of alle kwaliteiten samen.
- Elk product krijgt een eigen cel met zijn eigen icoon. Voor Production target vult de speler per product een doel per minuut in.

**Voorraden (Logistics).** Een aparte lijst items, elk met een eigen minimum. Komt de voorraad daaronder, dan wordt de waarde rood. Low stock warning toont het aantal items onder het minimum en noemt ze in de tooltip.

**Science packs (Research).** Dezelfde werkwijze, met een knop om alle science packs in één keer te kiezen.

**Recept (Production).** Een aparte lijst met recepten voor Recipe productivity bonus.

**Netwerk (Logistics).** Zoals bij Electricity: automatisch het netwerk met de meeste robots, of zelf een roboport aanwijzen. De keuze geldt per planeet. Om wisselen te voorkomen moet een ander netwerk twee controles achter elkaar meer dan twee keer zoveel robots hebben.

**Regels**
- Zonder gekozen producten toont de statistiek "–", met de uitleg waar je kiest.
- Alleen de lijst bepaalt de breedte van het paneel. Een andere waarde verschuift niets.
- Hooguit 20 producten per lijst.
- Verdwijnt een mod, dan verdwijnen alleen de producten van die mod uit de lijst.
- De lijsten staan per speler in de save, omdat Factorio-instellingen geen lijsten kennen.

Hoe deze lijsten en cellen eruitzien, en hoe je productie van verbruik onderscheidt, leg ik in fase 3 met screenshots voor.

## 9. Vijftien goedgekeurde punten

Alle aanbevelingen zijn goedgekeurd. Waar een verduidelijking geldt, staat die bij het punt.

De punten 9.8 en 9.12 gaan elk over twee statistieken.

### 9.1 Session duration
- **Beperking:** Factorio meldt niet rechtstreeks wanneer een sessie begint. De mod leidt dit af uit de melding bij het laden van de wereld.
- **Opties:** (a) tijd sinds het laden; (b) alleen in multiplayer tonen.
- **Besluit:** in singleplayer de tijd sinds het laden van de wereld, in multiplayer de tijd sinds het verbinden met de server. In multiplayer is de waarde daardoor gelijk aan Current session duration.

### 9.2 Game speed
- **Beperking:** de werkelijke UPS is voor mods niet beschikbaar.
- **Opties:** (a) de ingestelde snelheid, zoals 1×; (b) weglaten.
- **Aanbeveling: a.** De tooltip zegt dat vertraging door een zware fabriek niet zichtbaar is.

### 9.3 Connected electric networks
- **Verschil in definitie:** (a) het aantal netwerken dat via schakelaars met jouw netwerk verbonden is; (b) alle losse netwerken op de planeet.
- **Aanbeveling: a.** Dit past bij "connected", is exact en kost bijna niets. Optie b vraagt een extra aftastronde.
- **Tooltip:** "Networks that are connected to your network with closed power switches, including your own. Separate networks elsewhere on the planet are not counted." Gemeten: schakelaar open 1, schakelaar dicht 2.

### 9.4 Rockets launched per hour
- **Beperking:** er zijn geen tijdstippen van vóór de installatie.
- **Opties:** (a) "–" in het eerste uur; (b) vanaf 10 minuten omrekenen naar een uur.
- **Aanbeveling: a.** Optie b geeft in het begin sterk wisselende schattingen. Daarna is de waarde het exacte aantal in de laatste 60 minuten.

### 9.5 Pending construction jobs
- **Beperking:** Factorio geeft geen takenlijst voor robots en reparaties zijn niet te tellen.
- **Opties:** (a) ghosts, sloop- en upgradeopdrachten op de planeet; (b) alleen die binnen het gekozen netwerk.
- **Aanbeveling: a.** Zo zie je ook werk buiten bereik van je robots. De tooltip splitst de drie soorten uit.

### 9.6 Missing construction items
- **Beperking:** netwerken kunnen overlappen en items kunnen al onderweg zijn.
- **Opties:** (a) wat ghosts binnen het netwerk nodig hebben, min de voorraad; (b) alleen de melding van Factorio over ontbrekend materiaal.
- **Aanbeveling: a, als schatting.** De waarde is het aantal ontbrekende items, de tooltip noemt ze. Optie b telt geen aantallen en hangt af van de meldingsinstellingen.

### 9.7 Storage utilization
- **Verschil in definitie:** (a) gebruikte vakken in storage chests; (b) ook provider-, buffer- en requester chests.
- **Aanbeveling: a.** Storage chests zijn de plek waar robots hun overschot kwijt moeten. Lopen die vol, dan is er een probleem.

### 9.8 Buildings under attack en Active military alerts
- **Beperking:** dit komt uit de meldingen van Factorio. Die bleven in de test ongeveer een halve minuut staan. Ze zijn per speler en ontbreken als die speler ze uitzet.
- **Opties:** (a) deze meldingen gebruiken; (b) alle schade zelf volgen.
- **Aanbeveling: a.** Optie b wordt zwaar tijdens grote gevechten, precies wanneer het niet mag.

### 9.9 Buildings lost to enemies
- **Beperking:** de telling van Factorio gaat verder terug, maar telt ook gebouwen mee die je zelf vernietigt.
- **Opties:** (a) exact tellen vanaf de installatie; (b) de totale telling van Factorio tonen.
- **Aanbeveling: a.** Alleen die waarde klopt met de naam.

### 9.10 Damaged buildings
- **Beperking:** de zwaarste statistiek, want alle gebouwen moeten worden bekeken.
- **Opties:** (a) één ronde per minuut of langer; (b) schade en reparatie volgen via gebeurtenissen; (c) weglaten.
- **Aanbeveling: a.** Optie b is zwaar tijdens gevechten en mist reparaties door robots.

### 9.11 Solar intensity
- **Beperking:** op een platform geeft de gewone planeetwaarde een verkeerd getal. Dat is opgelost, zie hoofdstuk 2.
- **Opties:** (a) werkelijke sterkte op dit moment, dus 0% in de nacht; (b) alleen de maximale sterkte van de planeet.
- **Aanbeveling: a.** De tooltip toont ook het maximum.

### 9.12 Time until sunrise en Time until sunset
- **Verschil in definitie:** (a) het begin van de schemering; (b) het einde ervan.
- **Aanbeveling: a.** Sunrise is het moment waarop zonnepanelen weer beginnen, sunset het moment waarop hun opbrengst daalt. Op platforms staat er "–".

### 9.13 Deaths
- **Beperking:** Factorio houdt geen sterfgevallen per speler bij, alleen per force en planeet.
- **Opties:** (a) per speler, vanaf de installatie; (b) het totaal van de force, met verleden.
- **Aanbeveling: a.** De categorie Player gaat over jezelf.

### 9.14 Distance travelled
- **Onderzocht in fase 3:** de melding `on_player_changed_position` met de fysieke positie van het personage. Recht lopen: 88,8 echt en 88,0 gemeten. Rondjes: 89,3 en 88,0. Auto: 250,2 en 250,2. Elke seconde meten gaf bij rondjes maar 58,4.
- **Besluit:** altijd tellen vanaf de installatie, zonder periodieke meting. De waarde blijft een schatting (≈) door een afwijking van ongeveer 1%. Wisselen van planeet of een teleport telt niet mee.

### 9.15 Player locations
- **Beperking:** een lijst met spelers past niet in één waarde en zou het paneel laten verspringen.
- **Opties:** (a) het aantal plekken met teamgenoten, met de volledige lijst in de tooltip; (b) een zichtbare lijst in het paneel.
- **Besluit: a.** Planeten, ruimteplatforms en alle andere surfaces met een teamgenoot tellen mee.

## 10. Migratie

| Onderdeel | Wat er gebeurt |
|---|---|
| Zes statistieken in General, vijf in Electricity | Instellingen, volgorde en standaardwaarden blijven gelijk |
| Nieuwe statistieken in General en Electricity | Komen achter de bestaande, standaard uit |
| Research finished, Evolution en Pollution in de nieuwe categorie | Eigen instelling, standaard uit: `research-time-left`, `enemy-evolution` en `local-pollution` |
| Zeven nieuwe categorieën | Uit, met Top right en Horizontal. Hun statistieken staan ook uit |
| Versleepte en automatische plekken | Blijven staan |
| Save uit 1.2.0 of ouder | De bestaande omzetting blijft werken, ook voor nieuwe categorieën |
| Instellingen van 1.2.1 | Geen enkele naam verandert of vervalt |

Omdat in een nieuwe categorie ook alle statistieken uitstaan, verschijnt er na het aanzetten nog geen paneel. Quick settings toont dan de uitleg "Select at least one statistic."

## 11. Gedrag per situatie

| Situatie | Gedrag |
|---|---|
| Multiplayer | Spelers met dezelfde force en planeet delen metingen. Keuzes en tellingen zijn per speler |
| Remote View | Planeet- en netwerkwaarden volgen het bekeken oppervlak. Player blijft over je personage gaan |
| Mapeditor, Editor Extensions | Player toont "–" zonder personage. Staat het spel stil, dan ook de waarden |
| Zonder Space Age | Statistieken blijven beschikbaar. Zonder betekenis tonen ze "–", zoals vervuiling op een platform |
| Platform | Eigen stroomnetwerk en zonnesterkte. Geen vervuiling en geen zonsopgang |
| Andere mods | De remote interface verandert niet. Hun statistieken staan in General, elke seconde bijgewerkt |

## 12. Uitvoering en controle

**Volgorde van de commits in fase 4**
1. Indeling van statistieken, metingen en tooltips, zonder zichtbare verandering in de bestaande waarden
2. General en Electricity
3. Research
4. Production, met de productlijsten
5. Logistics, met netwerkkeuze en voorraden
6. Defense
7. Environment
8. Player
9. Multiplayer
10. Migratie, teksten, documentatie en changelog

**Tests in fase 5**
- Een dashboard van 1.2.1 is na de update op de pixel gelijk, met en zonder versleepte panelen.
- Met alles nieuw uit vindt geen enkele nieuwe meting plaats. Ik tel daarvoor de aanroepen.
- Waarden vergeleken met de eigen vensters van Factorio, met kwaliteit en met Space Age.
- Rekentijd met alle statistieken aan: gemiddeld hooguit 0,3 ms per tick, zwaarste aftastblok hooguit 0,7 ms.
- Opslaan en laden halverwege een ronde, en twee spelers op verschillende planeten.
- De bestaande testchecklist, ook zonder Space Age en met je volledige modlijst.

**Risico's**

| Risico | Maatregel |
|---|---|
| Een echte megabase is drukker dan de testfabriek | Blokken passen zich aan; de grenzen staan in `constants.lua` |
| Verschil tussen spelers in multiplayer | Alle tussenstanden in de save, en een test met twee spelers |
| Te veel cellen in één paneel | Terugloop over meerdere regels bestaat al; limiet van 20 producten |
| Ongeveer 140 regels in de instellingen van Factorio | Quick settings is de hoofdweg, per categorie gegroepeerd |

## 13. Visueel prototype (fase 3)

Goedgekeurd op 2027-01-01. De beelden staan in `build/prototype-1.3.0`, buiten git. De nieuwe waarden daarin zijn fictief; het releasepakket gebruikt alleen echte gegevens.

**Besluiten**

| Keuze | Besluit |
|---|---|
| Productie, verbruik en netto | Alles van een product in één cel, ook bij science packs. Elk onderdeel blijft apart in- en uit te schakelen |
| Veel rijen verticaal | Extra kolommen. Het aantal rijen per kolom volgt uit de beschikbare schermruimte en de GUI-schaal |
| Lange namen verticaal | Breder binnen de schermruimte. Wordt er toch afgekapt, dan staat de volledige naam of waarde in de tooltip |
| Waarschuwingsicoon | Alleen als er echt een probleem is |

**Aanvullende punten**
- Gekozen kwaliteit is herkenbaar aan het native kwaliteitsteken van Factorio.
- Tooltips noemen de eenheid en de gekozen meetperiode.
- Een ander aantal cijfers laat geen paneel verspringen.
- Alles van 1.2.1 blijft werken, en alle nieuwe categorieën en statistieken staan standaard uit.

**Gecontroleerd**
- Alle iconen bestaan, ook zonder Space Age.
- Een dashboard met alleen de elf bestaande statistieken heeft op alle vier posities, horizontaal en verticaal, dezelfde plaats en afmetingen als in 1.2.1.

**Bekende grens:** met 20 producten en drie statistieken raakt A verticaal het blok van de minimap bij 1920 × 1080. B past wel.
