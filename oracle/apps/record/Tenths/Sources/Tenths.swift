// What the tenth unseen batch showed: how far apart a stack puts rows of a symbol beside a text (RecipesApp), and which of a
// toolbar's items are shown when it is said outside of the navigation (onlybirds). One page after another, by "next".
import SwiftUI

@main
struct Tenths: App {
    var body: some Scene { WindowGroup { Pages() } }
}

struct Pages: View {
    @State private var page = 0
    var body: some View {
        switch page {
        case 0: rows { name, font in Image(systemName: name).font(font); Text("Padded").font(.callout).padding(4) }
        case 1: rows { name, font in Image(systemName: name).font(font); Text("Plain") }
        case 2: rows { name, font in Image(systemName: name).font(font) }
        case 3: rows { name, font in Image(systemName: name).font(font); Color.gray.frame(width: 20, height: 40) }
        case 4: rows { name, font in Color.gray.frame(width: 20, height: 40); Text("Text").font(font) }
        case 5: rows { name, font in Text("Large").font(.largeTitle).padding(4); Text("Text").font(font) }
        case 6: NavigationView { inside }.toolbar { outside }
        case 7: NavigationStack { inside }.toolbar { outside }
        case 8: NavigationStack { inside.toolbar { ToolbarItem(placement: .bottomBar) { Button("Inner") {} } } }.toolbar { outside }
        case 9: TabView { NavigationStack { inside }.tabItem { Label("One", systemImage: "star") } }.toolbar { outside }
        default: inside.toolbar { outside }
        }
    }

    private var next: some View { Button("next") { page += 1 } }

    private var inside: some View {
        VStack { Text("Page \(page)"); next }.navigationTitle("Title")
    }

    @ToolbarContentBuilder private var outside: some ToolbarContent {
        ToolbarItem(placement: .bottomBar) { Button {} label: { Label("Add", systemImage: "plus") } }
        ToolbarItem(placement: .topBarTrailing) { Button("Edit") {} }
    }

    /// Rows one under the other at the stack's own distance: what is between two bars is the rows and their distances.
    private func rows<Row: View>(@ViewBuilder _ row: @escaping (String, Font) -> Row) -> some View {
        VStack {
            next
            HStack(alignment: .top) {
                ForEach(Array([Font.body, .title2, .largeTitle].enumerated()), id: \.offset) { at, font in
                    VStack(alignment: .leading) {
                        mark("\(at) start")
                        ForEach(["circle", "square.and.arrow.up", "minus", "trash"], id: \.self) { name in
                            HStack { row(name, font) }.background(Color.yellow)
                                .accessibilityElement(children: .ignore).accessibilityLabel("\(at) \(name)")
                        }
                        mark("\(at) end")
                    }
                }
            }
        }
    }

    private func mark(_ name: String) -> some View {
        Color.red.frame(width: 30, height: 3).accessibilityElement().accessibilityLabel(name)
    }
}
