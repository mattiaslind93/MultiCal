import SwiftUI

struct PresenceRailView: View {
  let events: [CalendarEventValue]
  let people: [CalendarPerson]
  let day: Date
  let focusedPersonID: UUID?
  let hourHeight: CGFloat
  let calendar: Calendar

  var body: some View {
    GeometryReader { geometry in
      ZStack(alignment: .topTrailing) {
        RoundedRectangle(cornerRadius: 3)
          .fill(Color.secondary.opacity(0.08))
          .frame(width: MultiCalTheme.railWidth)
          .frame(maxHeight: .infinity)

        ForEach(events) { event in
          let frame = WeekGeometry.timedFrame(
            for: event,
            on: day,
            hourHeight: hourHeight,
            calendar: calendar
          )
          let person = people.first { $0.id == event.personID }

          PresenceRailSegment(
            event: event,
            person: person,
            collapsedHeight: frame.height,
            availableWidth: geometry.size.width,
            isDeemphasized: focusedPersonID != nil && focusedPersonID != event.personID
          )
          .offset(y: frame.y)
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
    }
  }
}

private struct PresenceRailSegment: View {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var isExpanded = false

  let event: CalendarEventValue
  let person: CalendarPerson?
  let collapsedHeight: CGFloat
  let availableWidth: CGFloat
  let isDeemphasized: Bool

  private var accent: Color {
    (person?.accent ?? event.accent).color
  }

  private var expandedWidth: CGFloat {
    min(184, max(118, availableWidth - 12))
  }

  private var visibleHeight: CGFloat {
    isExpanded ? max(48, collapsedHeight) : collapsedHeight
  }

  var body: some View {
    ZStack(alignment: .leading) {
      RoundedRectangle(cornerRadius: isExpanded ? 9 : 3)
        .fill(accent.opacity(isExpanded ? 0.96 : 0.82))
        .shadow(color: .black.opacity(isExpanded ? 0.20 : 0), radius: 8, y: 3)

      if isExpanded {
        HStack(spacing: 7) {
          if let person {
            AvatarView(person: person, size: 26)
          } else {
            Image(systemName: "person.crop.circle")
              .font(.title3)
          }

          VStack(alignment: .leading, spacing: 1) {
            Text(person?.name ?? "Annan person")
              .font(.caption2.weight(.semibold))
              .opacity(0.85)
            Text(event.title)
              .font(.caption.weight(.semibold))
              .lineLimit(1)
            Text(timeRange)
              .font(.caption2.monospacedDigit())
              .opacity(0.82)
          }

          Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 8)
      }
    }
    .frame(
      width: isExpanded ? expandedWidth : MultiCalTheme.railWidth,
      height: visibleHeight
    )
    .contentShape(Rectangle())
    .adaptivePresenceInteraction(isExpanded: $isExpanded)
    .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: isExpanded)
    .opacity(isDeemphasized ? 0.14 : 1)
    .blur(radius: isDeemphasized ? 0.7 : 0)
    .zIndex(isExpanded ? 100 : 1)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(accessibilityText)
    .accessibilityAddTraits(.isButton)
  }

  private var timeRange: String {
    let start = event.startDate.formatted(.dateTime.hour().minute())
    let end = event.endDate.formatted(.dateTime.hour().minute())
    return "\(start)–\(end)"
  }

  private var accessibilityText: String {
    "\(person?.name ?? "Annan person"), \(event.title), \(timeRange)"
  }
}

extension View {
  @ViewBuilder
  fileprivate func adaptivePresenceInteraction(isExpanded: Binding<Bool>) -> some View {
    #if os(macOS)
      onHover { hovering in
        isExpanded.wrappedValue = hovering
      }
    #else
      onTapGesture {
        isExpanded.wrappedValue.toggle()
      }
    #endif
  }
}
