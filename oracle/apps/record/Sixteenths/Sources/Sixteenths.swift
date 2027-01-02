import SwiftUI

// What the sixteenth unseen batch showed and its recordings do not settle: when a section's header asked for
// prominent is, and when a colour multiplied into a picture, a symbol and a label is seen.

@main
struct SixteenthsApp: App {
    var body: some Scene {
        WindowGroup {
            TabView {
                Headers().tabItem { Text("Headers") }
                ListWide().tabItem { Text("Wide") }
                Multiplied().tabItem { Text("Multiplied") }
            }
        }
    }
}

struct Headers: View {
    var body: some View {
        List {
            Section("Alone one") { Text("Row one") }
                .headerProminence(.increased)
            Section("Padded after") { Text("Row two") }
                .headerProminence(.increased)
                .padding(5)
            Section("Padded before") { Text("Row three") }
                .padding(5)
                .headerProminence(.increased)
            Section("Styled before") { Text("Row four") }
                .listStyle(.insetGrouped)
                .headerProminence(.increased)
            Section("Padded only") { Text("Row five") }
                .padding(5)
            Section("Plain one") { Text("Row six") }
        }
    }
}

struct ListWide: View {
    var body: some View {
        List {
            Section("First wide") { Text("Row one") }
            Section("Second wide") { Text("Row two") }
                .padding(5)
            Section { Text("Row three") } header: { Text("Third wide") }
        }
        .headerProminence(.increased)
    }
}

struct Multiplied: View {
    var body: some View {
        VStack(spacing: 20) {
            Image("white").resizable().frame(width: 60, height: 60).colorMultiply(.gray)
            Image("white").resizable().frame(width: 60, height: 60).colorMultiply(.red)
            Image("white").resizable().frame(width: 60, height: 60).colorMultiply(Color(red: 0.5, green: 0.5, blue: 0.5))
            Image(systemName: "heart.fill").font(.largeTitle).foregroundStyle(.white).colorMultiply(.gray)
            Text("Words").foregroundStyle(.orange).colorMultiply(Color(red: 0.5, green: 0.5, blue: 0.5))
            Rectangle().fill(.orange).frame(width: 60, height: 60).colorMultiply(Color(red: 0.5, green: 0.5, blue: 0.5))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black)
    }
}
