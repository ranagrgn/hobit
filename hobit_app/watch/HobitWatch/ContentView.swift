import SwiftUI

extension Color {
  /// hobit green, lightened for the black watch background.
  static let hobitMint = Color(red: 0.55, green: 0.80, blue: 0.70)
}

struct ContentView: View {
  @EnvironmentObject var session: WatchSessionManager

  var body: some View {
    NavigationStack {
      Group {
        if !session.hasData {
          message(icon: "iphone", text: "Open hobit on your iPhone to sync today's habits.")
        } else if !session.signedIn {
          message(icon: "person.crop.circle", text: "Log in on your iPhone first.")
        } else if session.habits.isEmpty {
          message(icon: "leaf", text: "No habits today. Enjoy the rest!")
        } else {
          List {
            Text("\(session.doneCount) of \(session.habits.count) done")
              .font(.headline)
              .foregroundStyle(Color.hobitMint)
              .listRowBackground(Color.clear)

            ForEach(session.habits) { habit in
              Button {
                session.toggle(habit)
              } label: {
                HStack(spacing: 8) {
                  Image(systemName: habit.done ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(habit.done ? Color.hobitMint : Color.secondary)
                  Text(habit.title)
                    .strikethrough(habit.done)
                    .lineLimit(2)
                  Spacer(minLength: 0)
                  if habit.priority >= 2 {
                    Image(systemName: "flag.fill")
                      .font(.caption2)
                      .foregroundStyle(Color.hobitMint)
                  }
                }
              }
              .accessibilityLabel("\(habit.title), \(habit.done ? "done" : "not done")")
            }
          }
        }
      }
      .navigationTitle("hobit")
    }
  }

  private func message(icon: String, text: String) -> some View {
    VStack(spacing: 8) {
      Image(systemName: icon)
        .font(.title2)
        .foregroundStyle(Color.hobitMint)
      Text(text)
        .font(.footnote)
        .multilineTextAlignment(.center)
    }
    .padding()
  }
}
