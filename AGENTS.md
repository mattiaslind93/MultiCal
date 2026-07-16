# MultiCal project rules

- Läs `README.md`, `docs/PRODUCT_PLAN.md`, `docs/ARCHITECTURE.md` och `docs/ROADMAP.md` innan större produkt- eller arkitekturändringar.
- Mac-versionen är första leveransyta, men domänmodeller, EventKit-adapter och återanvändbara SwiftUI-komponenter ska förbli multiplatform.
- Behåll EventKit bakom `CalendarDataProviding`; importera inte EventKit direkt i feature-vyer.
- Begär aldrig kalenderåtkomst automatiskt vid första start. En tydlig användarhandling ska föregå systemprompten.
- Spara inte eventtitel, tid, deltagare eller annan kalenderdata i appens preferenslager. Endast MultiCal-specifika profiler och assignments får lagras lokalt.
- Använd moderna SwiftUI-mönster (`@Observable`, `@State`, `@Environment`) och håll hover/tap-state lokalt.
- Bygg macOS-targeten efter kodändringar. Lägg till plattforms-QA när ändringen berör iPhone/iPad.
- Installera inga beroenden utan uttryckligt beslut. Commit, push och extern publicering kräver separat godkännande.
