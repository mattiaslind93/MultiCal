# Funktionsparitet med Apple Kalender

## Produktmål

MultiCal ska kännas som Apple Kalender i de dagliga kalenderuppgifterna. Den avsiktliga skillnaden är informationsmodellen för andra personer: egna events visas som vanliga kalenderblock, medan andras events grupperas per person och visas som Presence Rails.

Målet är inte att bygga ett nytt konto- eller synksystem. EventKit och användarens befintliga kalenderkonton förblir datakällan. När en systemfunktion inte kan eller bör ägas av MultiCal ska appen visa informationen och erbjuda en tydlig väg till Apple Kalender eller Systeminställningar.

## Vad prototypen redan täcker

- Dag-, vecko- och månadsvy med konsekvent periodnavigering.
- Veckovy med heldagsrad, egna eventkort och andra personers Presence Rails.
- EventKit-import efter en uttrycklig användarhandling.
- Lokal klassificering av kalendrar som egna, personkopplade eller oklassificerade.
- Skapa, redigera, flytta, storleksändra och radera lokala testevent i demoläge utan kalenderkonto.
- Grundfält för titel, kalender, start/slut, heldag och anteckningar.
- Lokala påminnelsenotiser i demoläget med behörighet först när användaren väljer en påminnelse; redigering, flytt och radering uppdaterar den väntande notisen.
- Visa/dölj personer och kalenderkällor samt lokal personprofil.

EventKit-kopplingen är fortfarande läsande. Skrivning till riktiga kalendrar ska inte beskrivas som klar förrän behörighet, skrivskyddade källor, felhantering och återkommande event har testats tillsammans.

## P0 – krävs för att ersätta Apple Kalender i vardagen

### 0. Första start och personklassificering

- Guidat flöde direkt efter EventKit-import: välj egna kalendrar, skapa personer, koppla andras kalendrar och ignorera irrelevanta källor.
- Bulkval och tydlig förhandsvisning så att en användare med många kalenderkonton inte behöver dra varje rad manuellt.
- Ett tomt planlager ska förklara att inga egna kalendrar är valda och erbjuda en direkt åtgärd.
- Oklassificerade kalendrar får inte se färdigkonfigurerade ut bara för att deras synlighetskontroll är aktiv.

### 1. Fullständig navigation och vyer

- Förfina dag-, vecko- och månadsvyerna och lägg till en riktig årsvy med konsekvent markerat datum.
- Gå till datum, Idag, föregående/nästa period och trackpad-gester.
- Sök över titel, plats, anteckningar och deltagare.
- Val av veckostart, fem eller sju dagar samt synliga arbetstimmar.

### 2. Robust eventlayout och direktmanipulation

- Kollisionslayout för överlappande egna events.
- Koppla den befintliga lokala direktmanipulationen — dra i tom yta för att skapa, dra mitten för att flytta och dra kanterna för att ändra längd — till EventKit.
- Korrekt rendering av återkommande instanser, heldag, fler-dagars och events som korsar midnatt.
- Undo/redo och tydlig bekräftelse vid destruktiva eller återkommande ändringar.

### 3. Komplett eventeditor

- Upprepning och slutvillkor, inklusive “bara denna”, “denna och framtida” och “alla”.
- Plats, rese-/restid och tidszon.
- Ett eller flera alarm och kontospecifika standardalarm.
- Inbjudna, deras svar, tillgänglighet och egen svarstatus.
- URL, videomöteslänk, anteckningar och bilagor där EventKit-källan stöder det.
- Flytta event mellan skrivbara kalendrar.

### 4. Inbjudningar och förändringar

- Synlig status för accepterad, kanske, avböjd och väntande.
- Inkorg eller badge för nya inbjudningar och ändrade delade events.
- Acceptera, kanske, avböj och föreslå ny tid där EventKit tillåter det.
- Skrivskyddade eller ofullständigt stödda flöden öppnas tydligt i Apple Kalender.

### 5. Datakorrekthet och driftsäkerhet

- Lyssna på EventKit-förändringar och uppdatera synligt intervall utan att tappa lokal personklassificering.
- Hantera nekad eller återkallad behörighet, borttagna kalendrar och skrivskyddade prenumerationer.
- Testa återkommande events, sommartid, tidszoner och kalenderdagar som inte är 24 timmar.
- Laddnings-, tom- och feltillstånd utan att gammal eventdata ser aktuell ut.

### 6. Mac-interaktion och tillgänglighet

- Full tangentbordsnavigering, fokusmarkering och Apple-lika menykommandon.
- VoiceOver-namn, värde och åtgärder för event, dagar, personer och närvarosegment.
- Reduce Motion, Increase Contrast, färgblindhetskontroll och förstoring.
- Fönsterrestaurering och stabilt beteende vid små och stora fönster.

## P1 – gör MultiCal till en stark daglig kalender

- Snabbskapande med naturligt språk och förslag från tidigare events.
- Tillgänglighetsvy för att hitta nästa gemensamma lediga tid.
- Påminnelser i kalendern när macOS/EventKit ger tillräckligt stöd.
- Inställningar för standardkalender, standardalarm, födelsedagar, helgdagar, veckonummer och tidszonstöd.
- Focus-filter och sparade person-/kalenderfilter.
- Säkra genvägar till konton, delning, prenumeration och import/export i Apple Kalender eller Systeminställningar.

## P2 – ekosystem och avancerad paritet

- App Intents/Siri, Spotlight och Shortcuts.
- Widgets och Handoff mellan Mac, iPhone och iPad.
- Separata eventfönster, utskrift och avancerade alternativa kalendersystem.
- iPad- och iPhone-komposition med samma domänmodell och plattformsspecifik navigation.

## Rekommenderad byggordning

1. Guidat första-start-flöde och personklassificering.
2. Datakorrekthet och återkommande events.
3. Dag-, månad- och årsvy samt sök/gå-till-datum.
4. Kollisionslayout och koppling av den lokala drag-/resize-interaktionen till EventKit.
5. Komplett eventeditor med plats, upprepning, alarm och deltagare.
6. Inbjudningar/notifieringar och tydlig Apple Kalender-handoff.
7. Tillgänglighet, tangentbord, prestanda och fönsterrestaurering.
8. Naturligt språk, gemensam tillgänglighet och Apple-ekosystemintegrationer.

## Apple-källor

- [Calendar User Guide for Mac](https://support.apple.com/guide/calendar/welcome/mac)
- [Add, modify, or delete events](https://support.apple.com/guide/calendar/icalwr13-events/mac)
- [Create or modify all-day or multiday events](https://support.apple.com/guide/calendar/icl1039/mac)
- [Set up or delete a repeating event](https://support.apple.com/guide/calendar/icl1018/mac)
- [Add location and travel time](https://support.apple.com/guide/calendar/icl43600/mac)
- [Set alerts for an event](https://support.apple.com/guide/calendar/icl1012/mac)
- [Invite people to events](https://support.apple.com/guide/calendar/icl1016/mac)
- [Reply to invitations](https://support.apple.com/guide/calendar/icl1019/mac)
- [Go to specific dates or change views](https://support.apple.com/guide/calendar/icl1010/mac)
- [Change the days and times displayed](https://support.apple.com/guide/calendar/icl1002/mac)
- [Subscribe to calendars](https://support.apple.com/guide/calendar/icl1022/mac)
- [Import or export calendars](https://support.apple.com/guide/calendar/icl1023/mac)
