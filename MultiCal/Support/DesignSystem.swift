import SwiftUI

#if os(macOS)
  import AppKit
#else
  import UIKit
#endif

enum MultiCalTheme {
  static let timeGutterWidth: CGFloat = 56
  static let minimumDayWidth: CGFloat = 138
  static let dayHeaderHeight: CGFloat = 54
  static let defaultHourHeight: CGFloat = 68
  static let railWidth: CGFloat = 8
  static let cornerRadius: CGFloat = 8
}

extension RGBAColor {
  var color: Color {
    Color(red: red, green: green, blue: blue, opacity: alpha)
  }
}

struct AvatarView: View {
  let person: CalendarPerson
  var size: CGFloat = 32

  var body: some View {
    Group {
      #if os(macOS)
        if let data = person.avatarData, let image = NSImage(data: data) {
          Image(nsImage: image)
            .resizable()
            .scaledToFill()
        } else {
          monogram
        }
      #else
        if let data = person.avatarData, let image = UIImage(data: data) {
          Image(uiImage: image)
            .resizable()
            .scaledToFill()
        } else {
          monogram
        }
      #endif
    }
    .frame(width: size, height: size)
    .clipShape(Circle())
    .accessibilityHidden(true)
  }

  private var monogram: some View {
    ZStack {
      Circle()
        .fill(person.accent.color.gradient)
      Text(person.monogram)
        .font(.system(size: size * 0.36, weight: .semibold, design: .rounded))
        .foregroundStyle(.white)
        .minimumScaleFactor(0.6)
    }
  }
}
