// What the thirteenth unseen batch raised, asked of iOS: which of two titles a bar shows (Shaadify), where a tab's page larger
// than the screen goes and what it does to the other tabs (Sismanoglou), a word carried to a place that takes an address
// (DuolingoDragDrop), a toolbar's destructive button (Jou).
import SwiftUI

@main
struct ThirteenthsApp: App { var body: some Scene { WindowGroup { Pages() } } }

struct Pages: View {
    @State private var page = 0
    var body: some View {
        Group {
            switch page {
            case 0: NavigationStack { Inner(kind: 0).navigationBarTitle("Outer") }
            case 1: NavigationStack { Inner(kind: 0).navigationTitle("Outer") }
            case 2: NavigationStack { Inner(kind: 1).navigationTitle("Outer") }
            case 3: NavigationStack { Text("Page").navigationTitle("Inner").navigationTitle("Outer") }
            case 4: NavigationStack { VStack { Text("Up").navigationTitle("First"); Text("Down").navigationTitle("Second") } }
            case 5: NavigationStack { Inner(kind: 2).navigationBarTitleDisplayMode(.large).navigationTitle("Outer") }
            case 6: NavigationStack { Inner(kind: 0).navigationBarTitle("Outer", displayMode: .inline) }
            case 7: Tabs()
            case 8: NavigationStack { VStack { Tabs().navigationTitle("Title").navigationBarTitleDisplayMode(.inline) } }
            case 9: Carried()
            case 10: Across(kind: 0)
            case 11: Across(kind: 1)
            case 12: Across(kind: 2)
            case 14: NavigationStack { Named().navigationTitle("Outer") }
            case 15: NavigationStack { Named() }
            case 13: NavigationStack { Across(kind: 1).navigationTitle("Title").navigationBarTitleDisplayMode(.inline) }
            default: NavigationStack { Text("Bar").toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel", role: .destructive) {} }
                ToolbarItem(placement: .confirmationAction) { Button("Done") {} }
                ToolbarItem(placement: .bottomBar) { Button("Delete", role: .destructive) {} }
            } }.tint(.purple)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .bottomTrailing) { Button("Next") { page += 1 }.font(.caption2).offset(x: -6, y: 20) }
    }
}

struct Inner: View {
    var kind: Int
    var body: some View {
        switch kind {
        case 0: Text("Page").navigationTitle("Inner")
        case 1: Text("Page").navigationBarTitle("Inner")
        default: Text("Page").navigationTitle("Inner").navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct Tabs: View {
    var body: some View {
        TabView {
            Form { Section("Plain") { Text("Row") } }.tabItem { Image(systemName: "house"); Text("Plain") }
            ZStack { Color.yellow; VStack { Text("Top"); Spacer(); Text("Middle"); Spacer(); Text("Bottom") } }.frame(width: 800, height: 800)
                .tabItem { Image(systemName: "star"); Text("Big") }
            NavigationView { Form { Section("In it") { Text("Row") } }.frame(width: 400, height: 700) }.frame(width: 800, height: 800)
                .tabItem { Image(systemName: "gear"); Text("Nested") }
            ScrollView(.horizontal) { HStack { Color.green.frame(width: 620); Text("End") } }
                .tabItem { Image(systemName: "heart"); Text("Across") }
        }
    }
}

/// What is scrolled sideways, and the safe area above and below it.
struct Across: View {
    var kind: Int
    var body: some View {
        ScrollView(.horizontal) {
            switch kind {
            case 0: HStack { Color.green.frame(width: 300); Text("End") }.background(.yellow)
            case 1: HStack { Color.green.frame(width: 300); Text("End") }.ignoresSafeArea()
            default: HStack { ForEach(0 ..< 4) { Text("Card \($0)").frame(width: 200, height: 300).background(.yellow) } }
            }
        }
    }
}

/// Tabs with titles and buttons of their own, in one stack.
struct Named: View {
    var body: some View {
        TabView {
            Text("Page one").navigationTitle("One").toolbar { Button("Act one") {} }.tabItem { Label("First", systemImage: "house") }
            Text("Page two").navigationTitle("Two").toolbar { Button("Act two") {} }.tabItem { Label("Second", systemImage: "star") }
            Text("Page three").tabItem { Label("Third", systemImage: "heart") }
        }
    }
}

struct Carried: View {
    @State private var got = "Nothing yet"
    var body: some View {
        VStack(spacing: 60) {
            Text("Word").frame(width: 120, height: 60).background(.yellow).onDrag { NSItemProvider(contentsOf: URL(string: "abc-123"))! }
            Text(got).frame(width: 240, height: 80).background(.mint)
                .onDrop(of: [.url], isTargeted: .constant(false)) { providers in
                    _ = providers.first?.loadObject(ofClass: URL.self) { url, error in got = url.map { "Got \($0)" } ?? "Failed" }
                    return false
                }
        }
    }
}
