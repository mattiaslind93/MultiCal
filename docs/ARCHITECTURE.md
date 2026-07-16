# Informations- och teknikarkitektur

## 1. Arkitekturmål

- En SwiftUI-kodbas för macOS, iPhone och iPad.
- Native plattformskomposition utan att duplicera domänlogik.
- EventKit isolerat bakom en adapter och aldrig direktkopplat till vyer.
- Lokal, testbar klassificering som inte försöker ändra EventKits kalendrar.
- Tydlig dataägare och smal observation för en scrolltung veckovy.

## 2. Lager

```text
MultiCalApp
└── CalendarWorkspaceModel (@Observable, MainActor)
    ├── CalendarDataProviding
    │   └── EventKitCalendarProvider (actor)
    ├── CalendarPreferencesStore (actor)
    ├── Kalender-/person-/eventvärden
    └── Förberäknade event per synlig dag

SwiftUI
├── NavigationSplitView
│   ├── CalendarSidebarView (hierarkisk person-outliner)
│   └── WeekCalendarView
├── PersonFocusBar
├── DayColumnView
│   ├── PrimaryEventCard
│   └── PresenceRailView
└── MultiCalSettingsView (macOS Settings scene)
```

## 3. Domänmodell

### `CalendarSource`

En appägd representation av en EventKit-kalender: stabilt identifierarvärde, namn, källnamn och färg. Inga `EKCalendar`-referenser lämnar infrastrukturnivån.

### `CalendarAssignment`

Lokal klassificering per kalenderidentifierare:

- `unclassified`
- `mine`
- `person(personID)` genom `role = person` + `personID`
- `ignored`

Assignmenten är länken mellan en teknisk kalenderkälla och en personmapp. Flera `CalendarSource` får peka på samma `CalendarPerson`; renderingslagret använder då personens färg och profil för samtliga händelser från dessa källor.

### `CalendarPerson`

En lokal profil och outliner-mapp med UUID, visningsnamn, monogram, accentfärg och valfri bilddata. EventKit saknar en generell ägaridentitet som passar produktmodellen, så kopplingen är uttryckligen användarstyrd genom drag-and-drop av kalenderkällor.

### `CalendarEventValue`

En kortlivad, appägd värdetyp med titel, start/slut, heldagsflagga, kalender-ID, person-ID och presentationslager. Den kan renderas och testas utan EventKit.

## 4. State och dataflöde

`CalendarWorkspaceModel` ägs en gång av appens rot och installeras i SwiftUI-miljön. Det är rimligt eftersom veckonavigering, personfokus, sidofält och kalenderdata är verkligt delat appstate. Feature-lokal hover/tap-expansion stannar däremot som `@State` i varje rail-segment.

Flöde vid import:

1. Användaren trycker **Anslut Apple Calendar**.
2. Modellen anropar `requestFullAccessToEvents()` via adaptern.
3. Adaptern hämtar kalendrar och events inom endast den synliga veckan.
4. EventKit-objekt mappas omedelbart till `Sendable` värdetyper.
5. Lokala assignments avgör om eventet hamnar i planlagret, en persons närvarolager eller ignoreras.
6. Personens färg och profilreferens appliceras på kortlivad presentationsdata; källkalenderns eventdata kopieras inte till preferenslagret.
7. Modellen bygger en dictionary per dag och person så att SwiftUI-vyer inte filtrerar och sorterar hela eventlistan i varje `body`-uppdatering.

## 5. EventKit och integritet

MultiCal behöver läsa event och måste därför begära **full access**; EventKit erbjuder inte read-only-åtkomst. Behörigheten begärs först efter en tydlig användarhandling. Native sandboxade Mac-appar behöver kalender-entitlement, vilket finns i `MultiCal.entitlements`.

Grundregler:

- Ett enda långlivat `EKEventStore` hålls inne i adaptern.
- Sökning begränsas till synligt datumintervall och körs utanför huvudaktören.
- Adaptern lyssnar senare på `EKEventStoreChanged` och invalidiserar aktuell vecka.
- Inga eventtitlar, tider eller deltagare sparas av MultiCal i första versionen.
- Endast personprofiler och kalenderklassificeringar kodas till `UserDefaults` i scaffolden; en senare migrering kan använda SwiftData om modellen växer.

## 6. Plattformskomposition

### Delas

- Domänmodeller och datumgeometri.
- EventKit-adapter och lokal preferenslagring.
- Fokuslogik, eventkort, profilkomponenter och rail-rendering.
- Färger, spacing och preview-fixtures.

### Mac först

- Bred `NavigationSplitView` med permanent sidofält.
- Hover-expansion, tangentbordsgenvägar och separat Settings-scen.
- Minsta rekommenderade fönsterbredd cirka 980 punkter.

### iPad

- Samma split view i regular width.
- Pointer hover där det finns; tap som alltid fungerande fallback.
- Möjlighet till inspector/floating detail senare.

### iPhone

- Split view kollapsar till stack.
- Veckan scrollar horisontellt; ett 3-dagarsläge blir sannolikt bättre standard än sju lika smala kolumner.
- Profilfältet blir en kompakt horisontell avatarremsa.

## 7. Rendering och prestanda

- Stable identity används för personer, kalendrar och events.
- Event grupperas per synlig dag när data eller vecka ändras.
- Närvaroevents grupperas därefter per person, oavsett vilken av personens underkalendrar de kommer från.
- Rail-layouten klipper varje tidsbestämt segment till en dagskolumn och placerar samtidiga personer i stabila parallella lanes.
- Endast kortlivad hover-state observeras av respektive rail-segment.
- Veckan hämtar ett begränsat intervall, inte hela EventKit-databasen.
- Överlappslayout ska senare förberäknas i en separat layoutmotor i stället för i SwiftUI `body`.
- Instruments/ETTrace används när verklig kalenderdata finns; ingen prestanda slutsats dras från demodata.

## 8. Projektstruktur

```text
MultiCal/
├── App/                 # App entry, root composition och workspace state
├── Domain/              # Plattformssnåla värdetyper och veckogeometri
├── Infrastructure/      # EventKit och lokal persistens
├── Features/
│   ├── Sidebar/
│   ├── Week/
│   └── Settings/
├── Support/             # Design tokens, avatar och demodata
└── Resources/           # Assets och macOS-entitlements
```

När funktionerna växer är nästa naturliga steg lokala Swift Packages: `MultiCalDomain`, `CalendarAccess` och `WeekFeature`. Scaffolden undviker paketdelning nu så att den första iterationen förblir enkel att öppna och bygga.

## 9. Teststrategi

- Enhetstest: veckointervall, dagklippning, y-position, assignment-mappning och persistensmigration.
- Snapshot/preview: laddad, tom, nekad behörighet, fokuserad person och tät rail.
- Integration: ett fejkat `CalendarDataProviding` för deterministisk import.
- UI-test på Mac: anslutningsknapp utan faktisk systemprompt i testmiljö, veckonavigering, hover/fokus och tangentbord.
- Manuell QA: återkommande events, heldagsevents, tidszon/DST, delade iCloud-kalendrar och mycket stora kalendermängder.
