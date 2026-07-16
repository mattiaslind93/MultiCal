# Produkt- och UX-plan

## Normerande målbild

Den valda designriktningen visas i [MultiCal target concept v1](design/multical-target-concept-v1.png). Bilden är normerande för kärnupplevelsen: vänsterspalten är en hierarkisk person-outliner och andras kalenderhändelser visas som tunna, lodräta linjesegment med personens profilbild vid segmentets startpunkt.

Detaljer kan förfinas under implementationen, men följande får inte ändras utan ett nytt produktbeslut:

- egna events visas som vanliga kalenderkort,
- andra personers tidsbestämda events visas som lodräta linjesegment inom exakt en dagskolumn,
- en person är en mapp som kan innehålla flera kalenderkällor,
- alla kalenderkällor under samma person ärver personens färg och profilbild i veckovyn.

## 1. Problem och mål

Vanliga kalenderappar behandlar varje synlig kalender som ungefär lika viktig. Det fungerar dåligt när någon prenumererar på sin partners, familjs eller kollegas kalender: om allt visas blir veckan stökig, men om kalendern stängs av försvinner viktig kontext.

MultiCal delar därför kalenderinformation i två visuella lager:

1. **Planlagret** — events i kalendrar som användaren klassificerat som sina egna.
2. **Närvarolagret** — events i kalendrar som lagts i en annan persons mapp.

Målet är inte att visa mindre information. Målet är att styra hur mycket uppmärksamhet informationen får innan den behövs.

### Primära jobb

- Se min egen vecka utan att andra kalendrar skymmer den.
- Upptäcka när en person är upptagen, tillgänglig eller påverkad av något.
- Snabbt förstå vad ett diskret närvarosegment betyder.
- Temporärt fokusera på en person utan att ändra permanenta kalenderfilter.
- Behålla Apple Calendar/EventKit som datakälla i stället för att skapa ännu ett separat kalendersystem.

### Avgränsning för första versionen

- Native Mac-app först.
- Veckovy är den primära ytan.
- Läsning från EventKit och lokal klassificering av kalendrar.
- Ingen server, inget konto och ingen synkning av privat metadata utanför Apple-ekosystemets befintliga kalenderlagring.
- iPhone/iPad delar domänmodeller, EventKit-adapter och SwiftUI-komponenter, men får plattformsspecifik komposition senare.

## 2. Produktprinciper

1. **Egen tid först.** Egna events får yta, text och full kontrast.
2. **Närvaro före detaljer.** Andras events visar först att något pågår; detaljer visas på begäran.
3. **Progressiv tydlighet.** Smal stapel → hover/tap-kort → fokuserat personläge.
4. **Tillfälligt fokus ska vara reversibelt.** Ett klick på samma profil eller “Alla” återställer vyn.
5. **Integritet är ett UI-tillstånd.** Demoläge före behörighet, tydlig åtkomststatus och ingen automatisk prompt vid första start.
6. **Kalenderdata förblir kalenderdata.** EventKit-objekt mappas till kortlivade värdetyper; endast MultiCals egna klassificeringar och personprofiler lagras lokalt.

## 3. Huvudflöden

### A. Första start

1. Appen visar en fungerande veckovy med märkt demodata.
2. En kort förklaring visar skillnaden mellan plan- och närvarolagret.
3. Användaren väljer **Anslut Apple Calendar**.
4. MultiCal förklarar varför full åtkomst behövs och anropar sedan EventKit.
5. Befintliga eventkalendrar importeras som **oklassificerade**.

### B. Organisera kalendrar som personer

1. Vänsterspalten visar en outliner med **Mina kalendrar**, personmappar och oklassificerade kalendrar.
2. En personmapp skapas med namn, accentfärg och profilbild.
3. En eller flera kalenderkällor dras in under personen som indragna barnrader.
4. Kalenderkällor kan flyttas mellan personmappar med drag-and-drop.
5. Synlighet kan styras både för hela personen och för en enskild kalenderkälla.
6. Assignments sparas lokalt mot EventKits stabila kalenderidentifierare; händelsedata lagras inte i preferenslagret.

### C. Läsa veckan

1. Egna events visas som vanliga kalenderkort.
2. Andras events visas som tunna lodräta segment i separata person-lanes inom respektive dag.
3. Segmentet använder personmappens färg och har personens lilla profilbild centrerad på sin övre ändpunkt.
4. Segmentets y-position och höjd motsvarar händelsens starttid och varaktighet. Det får aldrig korsa en dagsgräns.
5. Hover på Mac, eller tryck på touch, expanderar endast det aktuella segmentet med person, källkalender, titel och tid. Det ändrar inte övriga personers kontrast.
6. Hover eller aktivt fokus på personraden i outlinern fokuserar personen; andra personer tonas ned och egna events behålls som kontext.

### D. Återställa fokus

- Klicka på den valda personen igen, välj **Alla** eller tryck `Esc` på Mac.
- Fokus är en vyinställning och ändrar aldrig vilka kalendrar som är aktiva permanent.

## 4. Informationsarkitektur

### Appskal

- **Sidofält**
  - Idag
  - Vecka
  - Hierarkisk kalender-outliner
    - Mina kalendrar
    - Personmappar med profilbild, namn, färg och synlighetskontroll
    - Indragna kalenderkällor under respektive person
    - Oklassificerade kalenderkällor som kan dras till en person
    - Lägg till person
  - Åtkomst-/demostatus
- **Huvudyta**
  - Veckonavigering
  - Personfokus
  - Heldagsrad
  - Tidsgrid
  - Planlager
  - Närvarolager
- **Inställningar**
  - Kalendrar och personer
  - Visning
  - Integritet och behörighet

På Mac och iPad används `NavigationSplitView`. På iPhone kollapsar samma struktur till en stack, medan veckovyn får horisontell panorering och ett kompakt fokusfält.

## 5. Vald designriktning

### Presence Rail med person-outliner

Det här är produktens valda huvudkoncept och ska styra fortsatt implementation.

Varje dag har smala parallella person-lanes. Ett event i en annan persons kalender blir ett färgat lodrätt segment placerat efter starttid och längd. Segmentet begränsas alltid till sin dagskolumn. Flera samtidiga personer ligger parallellt; de sammanfogas inte på ett sätt som döljer vem linjen tillhör.

En liten cirkulär profilbild sitter på segmentets övre ändpunkt. Samma profilbild och accentfärg används i personmappen i outlinern. Om flera tekniska kalendrar ligger under samma person visas deras events med samma visuella personidentitet.

Vänsterspalten är en outliner där personen är föräldern och kalenderkällorna är barn. Outlinern ska kommunicera hierarki med disclosure-chevron, indrag och subtila kopplingslinjer. En kalender kan dras in i eller mellan personmappar.

**Interaktion**

- Hover expanderar segmentet in över dagens kolumn och visar profil, titel, tid och källkalender.
- På touch används ett första tryck för expansion och ett andra för detalj.
- Personfokus aktiveras från personraden i outlinern. Hover på ett segment påverkar bara segmentets egen detaljvisning.
- En checkbox på personmappen visar eller döljer alla barnkalendrar; barnrader kan styras individuellt.

**Styrkor**

- Extremt låg visuell belastning i normalläget.
- Behåller korrekt tidsposition och duration.
- Gör det lätt att skanna efter “någon annan är upptagen här” utan att läsa eventtitlar.

**Risker och motdrag**

- Mycket täta dagar kan skapa för många segment. Lös med klustring och en “+3”-indikator på låga zoomnivåer.
- Smal träffyta. Lös med större osynlig hit area, tangentbordsfokus och tillgänglighetsrotor/lista.
- Färg får inte vara enda informationsbärare. Profilbild, lane-position, fokusläge och VoiceOver-text kompletterar färgen; monogram används som fallback när foto saknas.

### Ej vald riktning — Ambient Bands

Andras events visas som mycket svaga, fullbredda bakgrundsband bakom den egna kalendern. Bandet saknar titel i normalläget men har en liten profilmarkör i kanten. När musen närmar sig bandet förstärks dess kontrast och en kompakt etikett visas.

**Interaktion**

- Hover förstärker endast det aktuella bandet.
- Profilfokus gör den valda personens band tydligare och låter egna event ligga kvar ovanpå.
- En densitetskontroll kan växla mellan “närvaro”, “titel vid hover” och “alltid titel”.

**Styrkor**

- Visar duration och överlapp mycket intuitivt.
- Bra för frågan “vad pågår runt mitt event?” eftersom bandet finns direkt bakom.
- Fungerar även när sidostapeln skulle bli överfull.

**Risker och motdrag**

- Kan sänka läsbarheten för egna event. Kräv låg opacitet och en neutral yta under primärkort.
- Flera samtidiga personer blir snabbt grumliga. Visa högst två band och klustra resten.
- Svårare att skilja bakgrundsdekor från interaktiv information. Använd konsekvent profilmarkör och pointer feedback.

Ambient Bands är inte en del av den planerade första versionen. Den kan endast återkomma som ett experiment efter att den normerande Presence Rail-riktningen har implementerats och validerats.

## 6. Visuellt system

- Egna event: semantisk kalenderfärg, 12–16 % tonad bakgrund, tydlig titel och tid.
- Andras närvaro: personens accentfärg, högre mättnad men mycket mindre yta.
- Oklassificerade events: neutral färg och frågetecken tills användaren gör ett val.
- Fokus från outlinern: vald person 100 %, egna event cirka 45–60 %, övriga personer 10–20 %. Kalenderhover ändrar inte andra events opacitet.
- Profil: foto när det finns; annars monogram med konsekvent personfärg. I veckovyn placeras profilen vid den lodräta linjens övre ändpunkt.
- Outliner: personraden är en mappnivå; kalenderkällor är indragna barnrader och ärver personens presentation i veckovyn.
- Motion: 120–180 ms för hover-expansion; respektera Reduce Motion.

## 7. Tillgänglighet

- Full tangentbordsnavigering i personfält, veckonavigering och rail-segment.
- Varje segment får en etikett i stil med “Elin, Tandläkare, tisdag 14:00–15:00”.
- Alternativ listvy för personer som inte kan tolka den visuella tidsgriden.
- Färg kompletteras av initial, form/mönster och text.
- Dynamic Type på iPhone/iPad; på Mac skalbar text och minsta träffyta 28 × 28 punkter.

## 8. Hypoteser att testa

1. Användare upptäcker konflikter lika bra med rail som med fullt synliga delade events.
2. Hover-expansion känns snabbare än att växla en hel kalender av/på.
3. Personfokus används för planering, inte bara för felsökning av en stökig vy.
4. 8 punkters rail är tillräckligt synlig men inte dominant.
5. Titel bör döljas som standard för andra personers events av både lugn- och integritetsskäl.
6. Profilbilden på linjens startpunkt räcker för att snabbt koppla ett segment till rätt personmapp.
7. Drag-and-drop till en personmapp är lättare att förstå än en separat klassificeringsskärm.

### Första användartest

Ge 5–7 personer tre uppgifter i en klickbar/prototypisk vecka:

- hitta en tid då både du och Elin är fria,
- förklara vad Elins markering på torsdag betyder,
- återgå till normal vecka efter personfokus.

Mät tid, fel, antalet filterbyten och subjektiv upplevd visuell belastning. Testa dessutom om deltagarna förstår att flera barnkalendrar ärver personens färg och profilbild. Ambient Bands behöver inte jämföras i det första testet.
