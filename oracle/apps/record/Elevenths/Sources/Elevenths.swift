// What the eleventh unseen batch showed: where a list that does not begin at a large title begins (spot-bvi), how wide a
// resizable symbol is (Zoomin), how far a text shrinks and what a frame that is not finite does (Emoji Quote), how far a
// scroll view goes to show the field that is edited (not-now), and how tall the keyboard of a password's page is
// (My-Secure-App). One page after another, by "next".
import SwiftUI

@main
struct Elevenths: App {
    var body: some Scene { WindowGroup { Pages() } }
}

struct Pages: View {
    @State private var page = 0
    var body: some View {
        switch page {
        case 0: titled { list.padding(.top) }
        case 1: titled { list.padding(.top, 60) }
        case 2: titled { VStack { Text("Over"); list } }
        case 3: titled { VStack { list; Text("Under") } }
        case 4: titled { VStack(spacing: 0) { Color.yellow.frame(height: 16); list } }
        case 5: titled { list.padding() }
        case 6: titled { ZStack { Color.yellow; list.padding(.top) } }
        case 7: titled { list.padding(.top).navigationBarTitleDisplayMode(.inline) }
        case 8: symbols
        case 9: shrunk
        case 10: frames
        case 11: Revealed(next: next, above: 260, hasBar: true).id(page)
        case 12: Revealed(next: next, above: 420, hasBar: true).id(page)
        case 13: Revealed(next: next, above: 420, hasBar: false).id(page)
        case 14: Secrets(next: next, names: ["Email"], secrets: ["Password"]).id(page)
        case 15: Secrets(next: next, names: ["Email"], secrets: ["Password", "Confirm"]).id(page)
        case 16: Secrets(next: next, names: [], secrets: ["Password"]).id(page)
        default: Secrets(next: next, names: ["First", "Last"], secrets: ["Password"]).id(page)
        }
    }

    private var next: AnyView { AnyView(Button("next") { page += 1 }) }

    private var list: some View { List { Text("Row 1"); Text("Row 2") } }

    private func titled<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        NavigationView { content().navigationTitle("Title").toolbar { next } }.id(page)
    }

    /// Resizable symbols 40 points high.
    private var symbols: some View {
        VStack {
            next
            ForEach([["chevron.compact.left", "chevron.left", "circle", "plus", "minus", "mic", "person"],
                     ["wifi", "trash", "star.fill", "xmark", "ellipsis", "magnifyingglass", "bolt.fill"],
                     ["cart", "heart", "envelope", "chevron.compact.up", "house.fill"]], id: \.self) { names in
                HStack {
                    ForEach(names, id: \.self) { name in
                        Image(systemName: name).resizable().scaledToFit().frame(height: name == "minus" || name == "ellipsis" || name.hasSuffix("up") ? 8 : 40).background(Color.yellow).accessibilityLabel(name)
                    }
                }
            }
        }
    }

    private static let text = "The goal of this page is to cover as many words as possible in one text, that is shown in less room than it asks for, and to learn how large it is then. Enjoy it."

    private var shrunk: some View {
        VStack {
            next
            ForEach([60, 90, 120, 150, 180], id: \.self) { height in
                Color.yellow.frame(width: 220, height: CGFloat(height))
                    .overlay(Text(Self.text).font(.title).fontWeight(.semibold).minimumScaleFactor(0.1).accessibilityLabel("text \(height)"))
            }
        }
    }

    private var frames: some View {
        VStack {
            next
            HStack {
                Text("side")
                Color.yellow.frame(width: .infinity, height: 50).accessibilityElement().accessibilityLabel("infinite width")
            }
            Color.green.frame(width: 50, height: .infinity).accessibilityElement().accessibilityLabel("infinite height")
            Color.red.frame(width: -10, height: 40).accessibilityElement().accessibilityLabel("negative width")
            Text("end")
        }
    }
}

struct Revealed: View {
    var next: AnyView
    var above: CGFloat
    var hasBar: Bool
    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack { next; Button("focus") { isFocused = true } }
            ScrollView {
                VStack(spacing: 0) {
                    Text("Top").frame(height: 20)
                    Color.yellow.frame(height: above)
                    TextField("Name", text: $text).font(.title3).focused($isFocused).padding(16).background(Color.gray.opacity(0.2))
                    Text("Below")
                    Color.green.frame(height: 700)
                }
            }
            if hasBar { Text("Bar").frame(maxWidth: .infinity).frame(height: 84).background(Color.orange) }
        }
    }
}

struct Secrets: View {
    var next: AnyView
    var names: [String]
    var secrets: [String]
    @State private var texts = ["", "", "", ""]
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack {
            HStack { next; Button("focus") { isFocused = true } }
            ForEach(names.indices, id: \.self) { i in
                if i == 0 { TextField(names[i], text: $texts[i]).focused($isFocused) } else { TextField(names[i], text: $texts[i]) }
            }
            ForEach(secrets.indices, id: \.self) { i in
                if i == 0, names.isEmpty { SecureField(secrets[i], text: $texts[2 + i]).focused($isFocused) } else { SecureField(secrets[i], text: $texts[2 + i]) }
            }
            Spacer()
            Text("End")
        }
    }
}
