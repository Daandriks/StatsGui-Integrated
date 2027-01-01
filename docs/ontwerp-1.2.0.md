# Technisch ontwerp Stats GUI Integrated 1.2.0

Status: ontwerp goedgekeurd op 1 januari 2027. De bevindingen uit het prototype staan in hoofdstuk 15 en wachten op goedkeuring. Er is nog geen modcode gewijzigd.

Alle maten zijn bij een GUI-schaal van 100%.

## 1. Vastgestelde keuzes

- Automatische standaardindeling op basis van de schermruimte
- Eén vergrendeling voor alle panelen
- Quick settings met links een categorielijst en rechts de instellingen
- De fout waarbij het dashboard over Quick settings valt, wordt opgelost
- Nieuwe teksten alleen in het Engels; bestaande vertalingen blijven

## 2. De hoofdregel

**Een wijziging aan één paneel verplaatst nooit een ander paneel.**

In 1.1.0 wordt de hele indeling bij iedere wijziging opnieuw berekend. In 1.2.0 krijgt elk paneel een eigen, opgeslagen plek. De mod berekent alleen een nieuwe plek voor het paneel dat je zelf wijzigt.

| Actie | Gewijzigd paneel | Andere panelen |
|---|---|---|
| Slepen | Blijft waar je het neerzet | Blijven staan |
| Horizontaal of verticaal maken | Blijft staan. Een automatisch geplaatst paneel dat daardoor een ander raakt, wijkt zelf uit | Blijven staan |
| Statistiek aan of uit | Zelfde als hierboven | Blijven staan |
| Verbergen en weer tonen | Komt terug op zijn oude plek | Blijven staan |
| Eén paneel resetten | Algemene layout en eerste vrije plek | Blijven staan |
| Vergrendelen of ontgrendelen | Waarden verschuiven niet | Blijven staan |
| Alles resetten | Terug naar de standaardindeling | Terug naar de standaardindeling |

De plekken worden alleen gezamenlijk opnieuw bepaald als:

- je alles reset;
- je de startkant of de algemene layout in de modinstellingen wijzigt;
- de resolutie, de GUI-schaal of het aantal modknoppen verandert.

Dit geldt alleen voor panelen die je nooit hebt versleept. Hun onderlinge volgorde blijft gelijk. Versleepte panelen houden hun afstand tot de dichtstbijzijnde schermranden, zoals in 1.1.0.

Een versleept paneel wijkt niet uit voor andere panelen. Het kan na een wijziging dus een ander paneel overlappen, want je hebt die plek zelf gekozen.

## 3. Gegevens per speler

`player_table.panels[groep]` vervangt de gezamenlijke velden `window`, `placement`, `labels` en dergelijke:

| Veld | Betekenis |
|---|---|
| `placement` | Zelfgekozen plek: afstand tot de dichtstbijzijnde randen. Leeg zolang je niet hebt gesleept |
| `slots` | Automatische plek, apart voor de gewone weergave en Remote View |
| `width`, `height` | Berekende afmetingen |
| `window`, `labels`, `shown_values`, `key` | Venster en laatst getoonde waarden van dit paneel |

Een automatische plek is een afstand tot de standaardhoek. De correcties voor FPS/UPS, klok en Remote View verschuiven daardoor alle automatische panelen samen.

Remote View krijgt eigen automatische plekken, omdat daar minder ruimte is. Bij terugkeer staan de panelen weer precies op hun gewone plek.

## 4. Standaardindeling

Een paneel krijgt de eerste vrije plek vanaf de minimap:

- **Horizontale panelen** vullen eerst een rij naar links en gaan daarna verder op de volgende rij.
- **Verticale panelen** vullen eerst een kolom naar beneden en gaan daarna verder in de volgende kolom.
- De ruimte voor modknoppen en, in Remote View, de lijst met oppervlakken blijft vrij.
- Staat de startkant op links, dan geldt hetzelfde vanaf linksboven, onder de modknoppen.

**De volgorde verandert.** General staat straks direct naast de minimap en Electricity links daarvan. In 1.1.0 is dat andersom. Dit volgt uit de hoofdregel: zet je Electricity aan, dan mag General niet opschuiven. Bestaande spelers houden hun huidige volgorde totdat ze alles resetten.

Berekend resultaat:

| Scherm | Twee horizontaal | Twee verticaal | Negen horizontaal | Negen verticaal |
|---|---|---|---|---|
| 2560x1440, 100% | Naast elkaar | Onder elkaar | Past | Past |
| 1920x1080, 100% | Naast elkaar | Onder elkaar | Past | Past |
| 1600x900, 100% | Naast elkaar | Onder elkaar | Past | Past |
| 1920x1080, 150% | Onder elkaar | Onder elkaar | Past | Zes passen |
| 1280x720, 100% | Onder elkaar | Onder elkaar | Past | Zes passen |
| 1920x1080, 200% | Onder elkaar | Onder elkaar | Past | Twee passen |

In Remote View is minder ruimte. De breedte van toekomstige groepen is een aanname (500 horizontaal, 346 verticaal). Is er geen vrije plek meer, dan komt een paneel in de standaardhoek bovenop een ander te staan, en kun je het verslepen. Nieuwe groepen staan standaard uit.

In een rekenmodel met 75.000 willekeurige acties (tonen, verbergen, layout, reset) verschoof geen ander paneel en ontstond geen overlap tussen automatische panelen. Dit toetst de regel, niet de uiteindelijke modcode.

## 5. Vergrendelen zonder verschuiving

In 1.1.0 maakt de sleepgreep het dashboard 16 pixels breder. Nieuwe oplossing:

| Situatie | Plaats van de greep | Gevolg |
|---|---|---|
| Horizontaal met titel | Links in het titelvak | Afmeting blijft gelijk |
| Verticaal met titel | In de titelbalk, zoals bij gewone Factorio-vensters | Afmeting blijft gelijk |
| Zonder titel | Aan de buitenkant, weg van de rand waaraan het paneel vastzit | Waarden blijven staan; het paneel wordt alleen daar 16 pixels groter |

Zonder titels kan de greep tijdens het ontgrendelen de rand van een aangrenzend paneel bedekken. Na vergrendelen is dat weg.

Beide titelgrepen zijn in een losse testomgeving met echte muisacties versleept. Het andere paneel bleef daarbij staan. De greep zonder titel en het verschil tussen vergrendeld en ontgrendeld worden in het prototype per pixel vergeleken.

## 6. Groepstitels

In 1.1.0 verschijnt een titel pas bij meer dan één zichtbare groep. Bij losse panelen heeft dat een ongewenst gevolg: zet je Electricity aan, dan krijgt General ook een titel en verschuift de inhoud van General.

| Optie | Voordeel | Nadeel |
|---|---|---|
| **A. Titel volgt alleen de instelling (advies)** | Panelen zijn volledig onafhankelijk | Wie alleen General gebruikt, ziet na de update een titel. Die is uit te zetten met *Show group headers* |
| B. Zoals 1.1.0 | Geen zichtbaar verschil na de update | General verandert als je een tweede groep toont of verbergt |

## 7. Layout per groep

Elke groep krijgt een modinstelling `statsgui-layout-<groep>` met drie waarden:

- *Default*: volgt de bestaande instelling *Layout*. Dit is de standaardwaarde.
- *Horizontal*
- *Vertical*

De bestaande voorkeur blijft zo ook in nieuwe werelden gelden. In Quick settings zie je per groep een gewone schakelaar Horizontal/Vertical. Zodra je die gebruikt, heeft die groep een eigen keuze. De algemene instelling blijft in het modinstellingenmenu staan.

## 8. Resetten

| Knop | Herstelt | Blijft gelijk |
|---|---|---|
| *Reset layout* bij een groep | Layout naar *Default* en positie van die groep | Andere panelen, statistieken, zichtbaarheid, vergrendeling |
| *Reset all layouts* bij Dashboard | Layout en positie van alle groepen; startkant rechts, layout horizontaal | Statistieken, zichtbaarheid, vergrendeling, netwerkkeuze |

Verborgen groepen doen mee met *Reset all layouts*.

## 9. Quick settings

### Indeling

Het venster bestaat uit een categorielijst van 170 breed en een instellingendeel van ongeveer 260 breed. Het geheel is ongeveer 460 breed, tegen ongeveer 660 nu.

| Categorie | Instellingen |
|---|---|
| Dashboard | Show dashboard, Lock position, Show group headers, Reset all layouts |
| General | Show group, Layout, statistieken, Reset layout |
| Electricity | Show group, Layout, statistieken, netwerk, Automatic network, Select network, Reset layout |

- Vóór elke groep staat Factorio's eigen statuslampje: **groen** is zichtbaar, **grijs** is verborgen. Een tooltip zegt hetzelfde in tekst.
- Staat het hele dashboard uit, dan zijn alle lampjes grijs en legt de tooltip uit waarom.
- De gekozen categorie is gemarkeerd. Het venster opent met de laatst gebruikte categorie.
- Alle onderdelen zijn standaard Factorio-componenten. Het modicoon blijft gelijk.
- De categorieën komen uit de bestaande groepenlijst in `groups.lua`.

### Met alle toekomstige categorieën

Dashboard plus negen groepen is in een losse testomgeving bekeken. Dat is ongeveer 458 breed en 330 hoog, dus het past ruim op 1280x720. Het venster wordt niet breder door extra groepen. Lijst en instellingen krijgen een maximale hoogte en scrollen daarboven. Dat is nodig bij 1920x1080 met een schaal van 200%.

### Altijd bereikbaar

1. Na het opbouwen of verslepen van een paneel gaat een geopend Quick settings naar voren. Dit lost de gevonden fout op.
2. Panelen kunnen niet over de modknoppen linksboven blijven staan. Een paneel dat daar terechtkomt, wordt er net onder geplaatst. Je opgeslagen plek verandert daardoor niet.
3. Quick settings opent altijd op zijn vaste plek onder de modknoppen.
4. Alle instellingen blijven ook via *Settings > Mod settings* bereikbaar.

## 10. Migratie

| Van | Aanpak |
|---|---|
| 1.1.0, standaardplek | De oude indeling wordt één keer nagerekend. Elk paneel krijgt precies die plek |
| 1.1.0, versleept | De plek van elk paneel binnen het oude venster wordt zijn eigen zelfgekozen plek |
| 1.1.0, verborgen groep | Krijgt bij de eerste keer tonen een vrije plek |
| 1.0.0 | Bestaande overstap, daarna de standaardindeling |
| Originele Stats GUI 1.7.0 | Bestaande overstap. De oude verticale voorkeur blijft |

Het oude venster wordt verwijderd voordat de nieuwe panelen verschijnen. Statistieken, zichtbaarheid, vergrendeling en netwerkkeuze worden niet aangeraakt.

Bekende beperkingen:

- De breedte van statistieken van andere mods is niet uitleesbaar. Daardoor kan bij die spelers een klein verschil ontstaan.
- Een paneel dat in 1.1.0 over de modknoppen stond, schuift eronder.
- Teruggaan van 1.2.0 naar 1.1.0 met een al opgeslagen wereld wordt niet ondersteund. Daarom komt er vóór installatie een back-up.

## 11. Wijzigingen in de code

| Bestand | Wijziging |
|---|---|
| `scripts/panel-layout.lua` (nieuw) | Vrije plek zoeken, schermgrenzen en modknoppenzone |
| `scripts/dashboard.lua` | Eén venster per groep; alleen het gewijzigde paneel herbouwen |
| `scripts/quick-settings.lua` | Categorielijst en instellingendeel |
| `scripts/player-data.lua` | Layout per groep en migratie vanuit 1.1.0 |
| `control.lua` | Sleepactie aan het juiste paneel koppelen; twee resetknoppen; categorie kiezen |
| `settings.lua` | Layoutinstelling per groep, gemaakt uit `groups.lua` |
| `locale/en` | Nieuwe teksten |

Ongewijzigd: `stats.lua`, `electric-network.lua`, `external-sensors.lua`, `preprocessors.lua`, `research-progress.lua`, `groups.lua` en de remote-interface `StatsGui`.

Een nieuwe groep in `groups.lua` krijgt automatisch een paneel, positie, layoutinstelling, categorie en resetknop. Alleen de berekening en de teksten moeten worden toegevoegd.

Het treinvenster verbergt straks alleen panelen die nog op hun automatische plek rechtsboven staan. In 1.1.0 geldt dat voor het hele dashboard.

## 12. Prestaties

- Eén update per seconde, zoals nu. Uitgeschakelde groepen en statistieken worden niet berekend.
- De stroommeting blijft gedeeld tussen spelers.
- Een wijziging herbouwt één paneel in plaats van alles.
- De positie wordt alleen opnieuw berekend als de plek, afmeting, resolutie, schaal of weergave verandert.

In fase 5 wordt dit gemeten tegen 1.1.0.

## 13. Te controleren in het prototype

- Waarden blijven per pixel staan bij vergrendelen en ontgrendelen, ook zonder titel en rechts uitgelijnd
- Quick settings blijft boven een paneel dat eroverheen wordt gesleept
- De modknoppen blijven vrij
- De gevraagde combinaties van horizontaal en verticaal, en een kleine resolutie
- Quick settings met twee en met negen groepen; de extra groepen bestaan alleen in de testomgeving

## 14. Buiten scope

Nieuwe statistieken of groepen, magnetisch vastklikken, panelen samenvoegen, FPS/UPS-metingen en een nieuwe vormgeving.

## 15. Bevindingen uit het prototype

Aanpassingen ten opzichte van de hoofdstukken hierboven:

- **Layout wijzigen:** een automatisch geplaatst paneel zoekt dan zelf opnieuw de eerste vrije plek. Zonder deze aanpassing bleef er een gat tussen twee verticale panelen. Andere panelen blijven staan.
- **Snelbalk:** de automatische indeling houdt onderin 180 pixels vrij en gebruikt die ruimte alleen als er geen andere plek is.
- **Show group headers:** deze algemene instelling verandert de afmeting van alle panelen. Automatische panelen worden daarom samen opnieuw ingedeeld.
- **Negen groepen bij 200%:** bij 1920x1080 passen de panelen niet allemaal. De tabel in hoofdstuk 4 was daar te gunstig.

Aandachtspunten voor de implementatie:

- Bij 150% schuift een rechts verankerd horizontaal paneel nog 1 pixel bij ontgrendelen, door afronding.
- Een titel langer dan ongeveer tien tekens past niet in het horizontale titelvak (Environment, en Production zodra de greep zichtbaar is). General en Electricity passen wel. Los dit op zodra er een groep met een langere naam komt.
- Op kleine schermen kan de volgorde of een gat blijven bestaan als je panelen na elkaar verticaal maakt, omdat het andere paneel niet mag opschuiven.

## 16. Afwijkingen in de implementatie

- **Verschuiving bij 150%:** opgelost. Een venster wordt uitgelijnd op de rand die blijft staan, met een maat die bij elke schaal een heel aantal pixels is.
- **Lange titels:** een groep kan in `groups.lua` een eigen `header_width` krijgen. Een titel wordt nooit afgekapt.
- **Te weinig ruimte:** panelen overlappen zo dat de greep van de andere panelen zichtbaar blijft, in plaats van allemaal in de hoek.
- **Migratie:** staat in een eigen bestand, `scripts/dashboard-migration.lua`. Groepen uit een versleept venster blijven aan dezelfde schermrand gekoppeld.
- **Quick settings:** vaste afmeting. De kop met de zichtbaarheid blijft staan, alleen de instellingen scrollen.
