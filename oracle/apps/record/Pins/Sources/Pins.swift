// Where a section's header stays while its rows go by, and how the next one pushes it out: in lazy stacks and
// grids that pin their headers or footers, and in lists. Asked because the real apps that use them (flight-log
// the first) are drawn without. (Rows of two sections with one identity between them are not drawn by iOS: each has its own.) One page after another, by "next"; the stacks are put at exact offsets by the
// buttons, the lists by a finger.
import SwiftUI

@main
struct Pins: App {
    var body: some Scene { WindowGroup { Pages() } }
}

struct Pages: View {
    @State private var page = 0
    @State private var position = ScrollPosition()
    @State private var taps = 0
    var body: some View {
        VStack(spacing: 0) {
            content.id(page).frame(maxWidth: .infinity, maxHeight: .infinity)
            HStack(spacing: 14) {
                Button("next") { position = ScrollPosition(); taps = 0; page += 1 }
                Button("100") { go(100) }
                Button("255") { go(255) }
                Button("400") { go(400) }
                Button("end") { position.scrollTo(edge: page == 6 ? .trailing : .bottom) }
                Text("taps \(taps)")
            }
            .frame(height: 40)
        }
    }

    private func go(_ to: CGFloat) { if page == 6 { position.scrollTo(x: to) } else { position.scrollTo(y: to) } }

    // A section is 270 long: a header of 30 and six rows of 40.
    @ViewBuilder private var content: some View {
        switch page {
        case 0: scroll { LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) { sections() } }
        case 1: scroll { LazyVStack(spacing: 0, pinnedViews: [.sectionFooters]) { sections(footer: true) } }
        case 2: scroll { LazyVStack(spacing: 8, pinnedViews: [.sectionHeaders, .sectionFooters]) { sections(footer: true) } }
        // Something above it in the same scroll view, room around it, headers as wide as their words and see-through.
        case 3:
            scroll {
                Text("above").frame(maxWidth: .infinity, minHeight: 60).background(.mint)
                LazyVStack(alignment: .leading, spacing: 0, pinnedViews: .sectionHeaders) {
                    ForEach(0 ..< 5, id: \.self) { s in Section { rows(s) } header: { Text("head \(s)").frame(height: 30) } }
                }
                .padding(20)
                Text("below").frame(maxWidth: .infinity, minHeight: 60).background(.mint)
            }
        case 4: scroll { LazyVGrid(columns: [GridItem(), GridItem()], spacing: 0, pinnedViews: [.sectionHeaders]) { sections(9) } }
        // Under a bar with a large title: what it is held by is the bar, not the screen's top.
        case 5:
            NavigationStack {
                scroll { LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) { sections() } }.navigationTitle("Pins")
            }
        case 6:
            ScrollView(.horizontal) {
                LazyHStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                    ForEach(0 ..< 5, id: \.self) { s in
                        Section { ForEach(s * 10 ..< s * 10 + 6, id: \.self) { n in Text("\(s).\(n - s * 10)").frame(width: 40, height: 100).background(tint(s, n - s * 10)) } }
                        header: { Text("h\(s)").frame(width: 30, height: 100).background(.yellow) }
                    }
                }
            }
            .scrollPosition($position)
        // Touched where it is held: the header's button, not the row it covers. A section without rows, one without a header.
        case 7:
            scroll {
                LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                    ForEach(0 ..< 5, id: \.self) { s in
                        Section {
                            if s != 1 { ForEach(0 ..< 6, id: \.self) { r in Button("row \(s).\(r)") { taps += 100 }.frame(maxWidth: .infinity, minHeight: 40).background(tint(s, r)) } }
                        } header: {
                            if s != 2 { Button("head \(s)") { taps += 1 }.frame(maxWidth: .infinity, minHeight: 30).background(.yellow) }
                        }
                    }
                }
            }
        // Held by nothing: no scroll view of its own, one that does not scroll its way.
        case 8:
            LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) { sections(2) }.frame(height: 300, alignment: .top).offset(y: -50).clipped()
        case 9: list.listStyle(.plain)
        case 10: list.listStyle(.inset)
        case 11: list.listStyle(.grouped)
        case 12: NavigationStack { list.listStyle(.plain).navigationTitle("Pins") }
        case 13: NavigationStack { list.listStyle(.plain).navigationTitle("Pins").navigationBarTitleDisplayMode(.inline) }
        // Headers of an app's own making, and footers.
        case 14:
            List {
                ForEach(0 ..< 5, id: \.self) { s in
                    Section { rows(s) } header: {
                        HStack { Image(systemName: "star"); Text("Head \(s)").font(.title2).foregroundStyle(.red); Spacer(); Text("6") }
                    } footer: { Text("foot \(s)") }
                }
            }
            .listStyle(.plain)
        case 15:
            List {
                ForEach(0 ..< 5, id: \.self) { s in
                    Section { rows(s) } header: { Text("Head \(s)").padding(10).frame(maxWidth: .infinity).background(.yellow) .listRowInsets(EdgeInsets()) }
                }
            }
            .listStyle(.plain).headerProminence(.increased)
        case 17: scroll { LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) { sections(footer: true) } }
        default:
            List { ForEach(0 ..< 5, id: \.self) { s in Section("Head \(s)") { rows(s) } } }
                .listStyle(.plain).scrollContentBackground(.hidden).background(.mint)
        }
    }

    private var list: some View {
        List {
            Text("alone")
            ForEach(0 ..< 5, id: \.self) { s in Section("Head \(s)") { ForEach(0 ..< 6, id: \.self) { r in Text("row \(s).\(r)") } } }
        }
    }

    private func scroll(@ViewBuilder _ inside: () -> some View) -> some View { ScrollView { inside() }.scrollPosition($position) }

    private func sections(_ count: Int = 5, footer: Bool = false) -> some View {
        ForEach(0 ..< count, id: \.self) { s in
            Section { rows(s) } header: {
                Text("head \(s)").frame(maxWidth: .infinity, minHeight: 30).background(.yellow)
            } footer: {
                if footer { Text("foot \(s)").frame(maxWidth: .infinity, minHeight: 30).background(.orange) }
            }
        }
    }

    private func rows(_ s: Int) -> some View {
        ForEach(s * 10 ..< s * 10 + 6, id: \.self) { n in Text("row \(s).\(n - s * 10)").frame(maxWidth: .infinity, minHeight: 40).background(tint(s, n - s * 10)) }
    }

    private func tint(_ s: Int, _ r: Int) -> Color { (s + r) % 2 == 0 ? Color(white: 0.85) : Color(red: 0.7, green: 0.85, blue: 1) }
}
