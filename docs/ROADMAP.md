# Milestones

Den detaljerade jämförelsen med Apples Kalender och prioriteringen för funktionsparitet finns i [APPLE_CALENDAR_PARITY.md](APPLE_CALENDAR_PARITY.md).

## M0 — Produkt- och teknikscaffold (nu)

**Utfall:** En byggbar Mac-first SwiftUI-app som konkretiserar kärnidén.

- Produktprincip, informationsarkitektur och två designkoncept.
- Normerande målbild för person-outliner, ärvd personidentitet och lodräta Presence Rails.
- Multiplatform Xcode-target för macOS 14 och iOS/iPadOS 17.
- Demodata, egna eventkort, Presence Rail, hover/tap-expansion och personfokus.
- EventKit-adapter, kalenderbehörighet och veckobegränsad import.
- Lokal person-/kalenderklassificering på grundnivå.
- README, projektregler och bygginstruktion.

**Exit:** Projektet bygger för macOS utan externa beroenden och veckovyn kan granskas direkt.

## M1 — EventKit-onboarding och datakorrekthet

- Förklarande permission sheet före systemprompt.
- Hierarkisk person-outliner med expanderbara personmappar och indragna kalenderkällor.
- Drag-and-drop av kalenderkällor in i och mellan personmappar.
- Synlighetskontroll för hel person respektive enskild kalenderkälla.
- Profilbild från Photos eller filval; Contacts endast som uttryckligt separat val.
- Lyssna på `EKEventStoreChanged` och uppdatera synlig vecka.
- Korrekt hantering av återkommande, fler-dagars- och heldagsevents.
- Tomt, laddning, nekad och återkallad behörighet som fullvärdiga UI-tillstånd.

**Exit:** En användare kan ansluta sina riktiga kalendrar, klassificera dem och återkomma till en beständig konfiguration.

## M2 — Veckovy och layoutmotor

- Kollisionslayout för överlappande egna events.
- Klustring av samtidiga rail-segment.
- Profilbild centrerad på varje segments övre ändpunkt och konsekvent färg från personmappen.
- Parallella person-lanes som bevarar identitet vid överlapp och aldrig korsar dagsgränser.
- Heldagsrad och all-day-närvaro.
- Nu-linje, arbets-/sovtid och zoomnivå.
- Tangentbordsnavigering, hover delay och escape-to-reset.
- Validera Presence Rail och person-outlinern mot den normerande målbilden i användartest.

**Exit:** Veckovyn fungerar med tät verklig data utan att tappa läsbarhet.

## M3 — Mac alpha

- Komplett eventredigering: återkommande events, plats, rese-/tidszonstöd, alarm, inbjudna, URL och bilagor där EventKit stöder det.
- Dag-, månad- och årsvy samt sök, gå-till-datum, personfilter och snabbkommandon.
- Flytta och storleksändra egna event direkt i kalendern samt korrekt kollisionslayout.
- Inbjudningsstatus och notifieringsflöden som kan stödjas säkert via EventKit; annars tydlig öppning i Apple Kalender.
- Eventdetalj och säker länk/öppning i Apple Kalender för funktioner som MultiCal inte äger.
- Menykommandon och fönsterrestaurering.
- VoiceOver, Reduce Motion, Increase Contrast och färgblindhets-QA.
- Enhets-, integration- och UI-testsvit.
- Instruments/ETTrace-profilering med stora kalenderdataset.

**Exit:** Daglig användning på Mac är stabil, tillgänglig och mätbart snabb.

## M4 — iPad och iPhone

- iPad: regular/compact split view, pointer och inspector.
- iPhone: 3-dagars standard, dagsvy och horisontell veckopanorering.
- Touchanpassad rail-expansion och större träffytor.
- Delade fixtures och beteendetest mellan plattformarna.

**Exit:** Samma mentala modell fungerar på alla tre plattformarna utan att Mac-layouten bara krymps.

## M5 — Beta och produktbeslut

- Integritetsgranskning och tydlig datadeklaration.
- Telemetri endast efter separat produktbeslut och opt-in; annars lokal kvalitetsloggning.
- Beta med hushåll/par/familjer och användare med delegerade jobbkalendrar.
- Beslut om redigering ska ske i MultiCal eller fortsätta via Apple Calendar/EventKit UI.
- Beslut om prissättning, distribution och App Store görs först efter validerad efterfrågan.
