// What the fourteenth unseen batch raised, asked of iOS: a title that a list's rows give (Landmarks), a picker beside a
// symbol in a row (Steady), a text editor in a form (Bookworm), a row's own insets (SwiftUI-ToDos-App), a line of emoji
// among words (BullseyeSwiftUI), what a narrow navigation lets out at its sides (SSSwiftUISideMenu).
import SwiftUI

@main
struct FourteenthsApp: App { var body: some Scene { WindowGroup { Pages() } } }

struct Pages: View {
    @State private var page = 0
    var body: some View {
        Group {
            switch page {
            case 0: NavigationView { List { Text("Head"); Rows(titled: true) } }
            case 1: NavigationStack { List { Text("Head"); Rows(titled: true) } }
            case 2: NavigationStack { List { Text("Head").navigationTitle("Title"); Rows() } }
            case 3: NavigationStack { List { Rows(titled: true) } }
            case 4: NavigationStack { Form { Section("Part") { Text("Head").navigationTitle("Title") }; Rows() } }
            case 5: NavigationStack { List { Section("Part") { Rows() }.navigationTitle("Title") } }
            case 6: NavigationStack { List { Text("Head").navigationTitle("Title").navigationBarTitleDisplayMode(.large); Rows() } }
            case 7: NavigationStack { ScrollView { LazyVStack { Rows(titled: true) } } }
            case 8: NavigationStack { ScrollView { VStack { Rows(titled: true) } } }
            case 9: NavigationStack { VStack { Text("Head"); List { Rows(titled: true) } } }
            case 10: NavigationStack { List { Text("Head").navigationTitle("Title") } }
            case 11: NavigationStack { List { Text("Head").navigationBarTitle("Title"); Rows() } }
            case 12: Picked()
            case 13: Edited()
            case 14: Typed()
            case 15: Inset()
            case 16: Emoji()
            case 17: NavigationStack { Wide() }.padding(40)
            case 18: NavigationView { Wide() }.padding(.horizontal, 40)
            case 19: NavigationStack { List { Rows() }.padding(.horizontal, -20).navigationTitle("Title") }.padding(.horizontal, 40)
            default: TabView { Wide().tabItem { Text("Tab") } }.padding(40)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .bottomTrailing) { Button("Next") { page += 1 }.font(.caption2).offset(x: -6, y: 20) }
    }
}

struct Rows: View {
    var titled = false
    var body: some View {
        ForEach(0 ..< 20) { n in
            if titled {
                NavigationLink("Row \(n)") { Text("Inside \(n)") }.navigationTitle("Title")
            } else {
                NavigationLink("Row \(n)") { Text("Inside \(n)") }
            }
        }
    }
}

struct Picked: View {
    @State private var one = 1
    @State private var on = true
    private var options: some View { ForEach(1 ..< 4) { Text("Option \($0)").tag($0) } }
    var body: some View {
        Form {
            Picker("Alone", selection: $one) { options }
            HStack { Image(systemName: "star"); Picker("Beside", selection: $one) { options } }
            HStack { Text("Words"); Spacer(); Picker("Hidden", selection: $one) { options }.labelsHidden() }
            HStack { Text("Menu"); Spacer(); Picker("Menu style", selection: $one) { options }.pickerStyle(.menu) }
            VStack(alignment: .leading) { Text("Over"); Picker("Under", selection: $one) { options } }
            HStack { Image(systemName: "star"); Toggle("Switch", isOn: $on) }
            HStack { Text("A menu"); Spacer(); Menu("Open") { Button("Act") {} } }
            HStack { Text("A button"); Spacer(); Button("Press") {} }
            HStack { Text("A stepper"); Stepper("Steps", value: $one) }
            HStack { Image(systemName: "star"); ColorPicker("Colour", selection: .constant(.red)) }
        }
    }
}

struct Edited: View {
    @State private var none = ""
    @State private var one = "One"
    @State private var three = "One\nTwo\nThree"
    @State private var many = (1 ... 9).map { "Line \($0)" }.joined(separator: "\n")
    var body: some View {
        Form {
            Section("None") { TextEditor(text: $none); Text("After none") }
            Section("One") { TextEditor(text: $one) }
            Section("Three") { TextEditor(text: $three) }
            Section("Nine") { TextEditor(text: $many) }
            Section("Sized") { TextEditor(text: $one).frame(height: 70) }
            Section("At least") { TextEditor(text: $one).frame(minHeight: 80) }
        }
    }
}

struct Typed: View {
    @State private var three = "One\nTwo\nThree"
    var body: some View {
        List {
            TextEditor(text: $three)
            HStack { Image(systemName: "star"); TextEditor(text: $three) }
            VStack { Text("Over"); TextEditor(text: $three) }
            ZStack { TextEditor(text: $three); Text("On it") }
            TextEditor(text: $three).font(.title)
            TextEditor(text: $three).listRowInsets(EdgeInsets())
            Text("After")
        }
    }
}

struct Inset: View {
    private let given = EdgeInsets(top: 15, leading: 10, bottom: 15, trailing: 15)
    var body: some View {
        NavigationStack {
            List {
                Text("Text").listRowInsets(given)
                NavigationLink("Link") { Text("In") }.listRowInsets(given)
                HStack { Circle().frame(width: 27); Text("Circle") }.listRowInsets(given)
                HStack { ZStack { Circle().frame(width: 27); Image(systemName: "star").font(.footnote) }; Text("Both") }.listRowInsets(given)
                NavigationLink { Text("In") } label: { HStack { Circle().frame(width: 27); Text("Circle link") } }.listRowInsets(given)
                HStack { Circle().frame(width: 27); Text("Circle, no insets") }
                HStack { Circle().frame(width: 40); Text("Wider circle") }
                HStack { Rectangle().frame(width: 40); Text("Rectangle") }
                ForEach(0 ..< 2) { n in NavigationLink { Text("In") } label: { Text("Each \(n)") }.listRowInsets(given) }
                ForEach(0 ..< 2) { n in NavigationLink { Text("In") } label: { Text("Deleted \(n)") }.listRowInsets(given) }.onDelete { _ in }
            }
        }
    }
}

struct Emoji: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Group {
                Text("🎯🎯🎯").font(.footnote)
                Text("🎯🎯🎯\nWords of two").font(.footnote)
                Text("🎯🎯🎯\nWords of two\nAnd three").font(.footnote).lineSpacing(4)
                Text("🎯🎯🎯\nWORDS OF TWO\nAND THREE").bold().kerning(2).font(.footnote).lineSpacing(4)
                Text("Words 🎯 and\nwords").font(.footnote)
                Text("🎯").font(.body)
                Text("🎯\nWords").font(.body)
                Text("Words 🎯\nWords 🎯\nWords").font(.body)
            }
            .background(.yellow)
            Group {
                Text("🎯\nWords").font(.caption)
                Text("🎯\nWords").font(.headline)
                Text("🎯\nWords").font(.title2)
                Text("🎯\nWords").font(.largeTitle)
                Text("🎯\nWords").font(.system(size: 50))
            }
            .background(.mint)
        }
    }
}

/// Wider and higher than what it is given.
struct Wide: View {
    var body: some View {
        ZStack { Color.green.frame(width: 440, height: 900); Color.yellow.padding(-15); Text("Wide") }
    }
}
