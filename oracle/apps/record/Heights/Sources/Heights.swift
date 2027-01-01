// How high iOS makes what the Fourteenths left open: a row by its own insets, a text editor in a row of a form that a
// stack, a push or a sheet shows, lines with a spacing of their own, a level whose title its rows give when it is pushed.
import SwiftUI

@main
struct HeightsApp: App { var body: some Scene { WindowGroup { Pages() } } }

struct Pages: View {
    @State private var page = 0
    @State private var isSheet = false
    var body: some View {
        Group {
            switch page {
            case 0: Insets()
            case 1: Spaced()
            case 2: NavigationStack { Editors().navigationTitle("Title") }
            case 3: NavigationStack { NavigationLink("Push") { Editors().navigationTitle("Title") } }
            case 4: Button("Sheet") { isSheet = true }.sheet(isPresented: $isSheet) { Editors() }
            case 5: NavigationStack { List { NavigationLink("Push titled") { Titled(mode: .automatic) } }.navigationTitle("Title") }
            case 6: Loose()
            default: NavigationStack { List { NavigationLink("Push large") { Titled(mode: .large) } } .navigationTitle("Title").navigationBarTitleDisplayMode(.inline) }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .bottomTrailing) { Button("Next") { page += 1 }.font(.caption2).offset(x: -6, y: 20) }
    }
}

struct Titled: View {
    var mode: NavigationBarItem.TitleDisplayMode
    var body: some View {
        List { Text("Head").navigationTitle("Inside").navigationBarTitleDisplayMode(mode); ForEach(0 ..< 5) { Text("Row \($0)") } }
    }
}

struct Insets: View {
    private func row(_ name: String, _ top: CGFloat, _ bottom: CGFloat) -> some View {
        Text(name).listRowInsets(EdgeInsets(top: top, leading: 20, bottom: bottom, trailing: 20))
    }
    var body: some View {
        List {
            Section {
                row("None", 0, 0)
                row("Twelve", 12, 12)
                row("Twenty", 20, 20)
                row("Thirty", 30, 30)
                row("Above 30", 30, 0)
                row("Under 30", 0, 30)
            }
            Section {
                Color.red.frame(height: 36).listRowInsets(EdgeInsets(top: 15, leading: 20, bottom: 15, trailing: 20))
                Color.green.frame(height: 40).listRowInsets(EdgeInsets(top: 15, leading: 20, bottom: 15, trailing: 20))
                Color.blue.frame(height: 40).listRowInsets(EdgeInsets(top: 1, leading: 20, bottom: 1, trailing: 20))
                Color.orange.frame(height: 30).listRowInsets(EdgeInsets(top: 10, leading: 20, bottom: 20, trailing: 20))
                Color.pink.frame(height: 50).listRowInsets(EdgeInsets(top: 10, leading: 20, bottom: 20, trailing: 20))
                Text("After")
            }
        }
    }
}

struct Spaced: View {
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) { lines(.footnote, [0, 1, 2, 3, 4, 10]) }
            VStack(alignment: .leading, spacing: 8) { lines(.body, [0, 1, 2, 3, 4, 10]) }
            VStack(alignment: .leading, spacing: 8) { lines(.title2, [0, 1, 4, 10]) }
            VStack(alignment: .leading, spacing: 8) { lines(.system(size: 17), [0, 1, 4, 10]) }
        }
    }
    private func lines(_ font: Font, _ spaces: [CGFloat]) -> some View {
        ForEach(spaces, id: \.self) { n in Text("L\(Int(n))\nTwo\nThree").font(font).lineSpacing(n).background(.yellow) }
    }
}

struct Editors: View {
    @State private var none = ""
    @State private var three = "One\nTwo\nThree"
    var body: some View {
        Form {
            Section("None") { TextEditor(text: $none); Text("After none") }
            Section("Three") { TextEditor(text: $three) }
            Section("Title") { TextEditor(text: $three).font(.title) }
        }
    }
}

/// Out of a list.
struct Loose: View {
    @State private var three = "One\nTwo\nThree"
    var body: some View {
        ScrollView {
            VStack {
                Text("Over")
                TextEditor(text: $three).border(.red)
                TextEditor(text: $three).fixedSize(horizontal: false, vertical: true).border(.green)
                TextEditor(text: $three).frame(minHeight: 30).border(.blue)
                Text("Under")
            }
        }
    }
}
