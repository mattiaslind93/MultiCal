# MultiCal

MultiCal är en Mac-first kalenderapp för delade liv. Den visar den egna tiden tydligt och lägger andra personers kalendernärvaro i ett lugnare, sekundärt lager.

Det här repot innehåller:

- en produkt- och UX-plan med två alternativa visningskoncept,
- en native SwiftUI-shell för macOS, iPhone och iPad,
- en EventKit-adapter som kan läsa användarens befintliga Apple-kalendrar efter ett uttryckligt godkännande,
- en hierarkisk person-outliner där flera kalendrar kan grupperas under samma person,
- lokal klassificering av kalendrar som **min**, **en annan persons**, **ignorerad** eller **oklassificerad**,
- en första veckovy med närvarostapel, hover-expansion och personfokus.

## Produktprincip

> Min kalender är planen. Andras kalendrar är kontext.

MultiCal ska minska risken att missa sådant som påverkar vardagen utan att göra en delad kalender lika visuellt dominant som den egna.

## Prototypen

Appen startar med tydligt märkt demodata så att interaktionen går att utvärdera utan att ge kalenderåtkomst. Välj **Anslut Apple Calendar** för att begära full EventKit-åtkomst och läsa riktiga kalendrar. Ingen data skickas från enheten.

I det lokala demoläget kan appen användas utan kalenderkonto: skapa, redigera, flytta och radera testevent, välja lokala påminnelsenotiser samt växla mellan dag, vecka och månad. Notisbehörighet begärs först när en påminnelse faktiskt sparas. I veckovyn:

- egna events ligger som vanliga kort i huvudytan,
- andras events komprimeras till tunna lodräta linjesegment i varje dag; segmenten ärver personmappens färg och markeras med personens profilbild,
- på Mac expanderar ett segment vid hover; på touch expanderar det vid tryck,
- profilcirklarna ovanför veckan isolerar en person temporärt och tonar ned övriga lager.

## Öppna och bygg

Krav: Xcode 26 eller senare rekommenderas.

1. Öppna `MultiCal.xcodeproj`.
2. Välj schemat `MultiCal` och destinationen **My Mac**.
3. Kör appen.

Kommandoradsbygge:

```sh
xcodebuild \
  -project MultiCal.xcodeproj \
  -scheme MultiCal \
  -destination 'platform=macOS' \
  -derivedDataPath .build/DerivedData \
  CODE_SIGNING_ALLOWED=NO \
  build
```

## Dokumentation

- [Produkt- och UX-plan](docs/PRODUCT_PLAN.md)
- [Informations- och teknikarkitektur](docs/ARCHITECTURE.md)
- [Milestones](docs/ROADMAP.md)
- [Funktionsparitet med Apple Kalender](docs/APPLE_CALENDAR_PARITY.md)

## Plattformar och integritet

Projektet har en multiplatform-target med macOS 14 och iOS/iPadOS 17 som lägsta version. Mac-appen använder App Sandbox och kalender-entitlement. EventKit kräver full kalenderåtkomst för att läsa events; MultiCal ber inte om den åtkomsten förrän användaren själv väljer att ansluta kalendern.

Apple-referenser:

- [Accessing the event store](https://developer.apple.com/documentation/eventkit/accessing-the-event-store)
- [EKEventStore](https://developer.apple.com/documentation/eventkit/ekeventstore)
- [NavigationSplitView](https://developer.apple.com/documentation/swiftui/navigationsplitview)

## Status

Detta är en validerbar produkt- och arkitekturscaffold, inte en färdig kalenderersättare. EventKit-import, lokal person-/kalenderklassificering, dag/vecka/månad och en lokal testevent-editor med drag för att skapa, flytta och ändra längd finns på grundnivå. Skrivning till EventKit, återkommande events, konfliktlayout och full tillgänglighets-/prestanda-QA hör till kommande milestones.
