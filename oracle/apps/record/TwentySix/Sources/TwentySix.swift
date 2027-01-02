import SwiftUI

// What iOS 26 draws another way than 18, one thing a page: each says its size in XCTest's reading and its look in the picture.
// The page is a launch argument: `-page 5`.

@main
struct TwentySixApp: App {
    var body: some Scene { WindowGroup { Pages() } }
}

struct Pages: View {
    private let page = UserDefaults.standard.integer(forKey: "page")
    var body: some View {
        switch page {
        case 0: LargeTitle()
        case 1: Pushed()
        case 2: ManyButtons()
        case 3: Tabs()
        case 4: TabsWithSearch()
        case 5: Buttons()
        case 6: Sizes()
        case 7: Controls()
        case 8: Glass()
        case 9: Searched()
        case 10: HalfSheet()
        case 11: WholeSheet()
        case 12: Asked()
        case 13: Chosen()
        case 14: FormPage()
        case 15: PlainList()
        case 16: BottomBar()
        case 17: Shapes()
        case 18: Scrolled()
        case 19: Colors()
        case 20: Colors().preferredColorScheme(.dark)
        case 21: LargeTitle().preferredColorScheme(.dark)
        case 22: MixedBar()
        case 23: TabsOverStack()
        case 24: TallRows()
        case 25: Controls().background(.background).preferredColorScheme(.dark)
        case 26: GroupedList()
        case 27: ButtonRows()
        case 28: Buttons().frame(maxWidth: .infinity, maxHeight: .infinity).background(.background).preferredColorScheme(.dark)
        case 29: LeadingAfterBack()
        case 30: SheetList()
        case 31: TwoButtons(count: 2)
        case 32: TwoButtons(count: 3)
        case 33: DialogOnPage()
        case 34: Scrolled().preferredColorScheme(.dark)
        case 35: Minimised()
        case 36: SearchInTab()
        case 37: Accessory()
        case 38: OwnTabLabel()
        case 39: Tabs().preferredColorScheme(.dark)
        case 40: GlassOverDark()
        case 41: TwoButtons(count: 2).preferredColorScheme(.dark)
        case 42: Chosen().frame(maxWidth: .infinity, maxHeight: .infinity).background(.background).preferredColorScheme(.dark)
        case 43: Swiped()
        case 44: Fields()
        case 45: SearchAlways()
        case 46: Principal()
        case 47: Confirming()
        case 48: Confirming(isDisabled: true)
        case 49: Confirming(isInSheet: true)
        case 50: Confirming(isInSheet: true, isDisabled: true)
        case 51: SheetGround(ground: AnyView(Color.red.opacity(0.4)))
        case 52: SheetGround(ground: AnyView(Color.clear))
        case 53: SheetGround(ground: AnyView(Color.red.opacity(0.4)), isLow: true)
        case 54: SheetGround(ground: AnyView(Color.clear), isLow: true)
        case 55: SheetGround(style: AnyShapeStyle(.ultraThinMaterial))
        case 56: OnKeyboard()
        case 57: OnKeyboard(isNumber: true)
        case 58: OnKeyboard(isText: true)
        case 59: Editors()
        case 60: Turned()
        case 61: Confirming(hasTint: true)
        case 62: GradientsInRows()
        case 63: Meshes()
        default: Principal()
        }
    }
}

struct TwoButtons: View {
    var count: Int
    @State private var shown = true
    var body: some View {
        List(0 ..< 20) { Text("Under \($0)") }
            .alert("Delete the file?", isPresented: $shown) {
                Button("Delete", role: .destructive) {}
                if count == 3 { Button("Keep a copy") {} }
                Button("Cancel", role: .cancel) {}
            } message: { Text("It cannot be brought back.") }
    }
}

struct DialogOnPage: View {
    @State private var shown = true
    var body: some View {
        NavigationStack {
            List(0 ..< 20) { Text("Under \($0)") }
                .navigationTitle("Page")
                .confirmationDialog("Which one?", isPresented: $shown, titleVisibility: .visible) {
                    Button("First") {}
                    Button("Remove", role: .destructive) {}
                } message: { Text("Say which.") }
        }
    }
}

struct Minimised: View {
    var body: some View {
        TabView {
            Tab("First", systemImage: "house") { List(0 ..< 40) { Text("Line \($0)") } }
            Tab("Second", systemImage: "star") { Text("Second") }
            Tab("Find", systemImage: "magnifyingglass", role: .search) { Text("Find") }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
    }
}

struct SearchInTab: View {
    @State private var text = ""
    var body: some View {
        TabView {
            Tab("First", systemImage: "house") {
                NavigationStack { List(0 ..< 20) { Text("Line \($0)") }.navigationTitle("In a tab").searchable(text: $text, prompt: "Look for") }
            }
            Tab("Second", systemImage: "star") { Text("Second") }
        }
    }
}

struct Accessory: View {
    var body: some View {
        TabView {
            Tab("First", systemImage: "house") { List(0 ..< 40) { Text("Line \($0)") } }
            Tab("Second", systemImage: "star") { Text("Second") }
        }
        .tabViewBottomAccessory { HStack { Image(systemName: "music.note"); Text("Now playing"); Spacer(); Button("Play", systemImage: "play.fill") {}.labelStyle(.iconOnly) }.padding(.horizontal) }
    }
}

struct OwnTabLabel: View {
    struct Side: LabelStyle {
        func makeBody(configuration: Configuration) -> some View { HStack { configuration.icon; configuration.title } }
    }
    struct Named: View {
        @Environment(\.colorScheme) private var scheme
        var body: some View { Label("By a view", systemImage: "circle").labelStyle(Side()) }
    }
    var body: some View {
        TabView {
            Tab { Text("One") } label: { Label("Styled", systemImage: "house").labelStyle(Side()) }
            Tab { Text("Two") } label: { AnyView(Named()) }
            Tab { Text("Three") } label: { HStack { Text("Stack"); Image(systemName: "star") } }
        }
    }
}

struct GlassOverDark: View {
    var body: some View {
        VStack(spacing: 30) {
            Text("Regular").padding().glassEffect()
            Text("Clear").padding().glassEffect(.clear)
            Button("Glass") {}.buttonStyle(.glass)
            Button("Prominent") {}.buttonStyle(.glassProminent)
            Text("Tinted").padding().glassEffect(.regular.tint(.orange))
            Image(systemName: "star").padding().glassEffect(.regular, in: .circle)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black)
    }
}

struct Swiped: View {
    var body: some View {
        List {
            ForEach(0 ..< 4) { n in
                Text("Row \(n)")
                    .swipeActions { Button("Delete", systemImage: "trash", role: .destructive) {}; Button("Flag", systemImage: "flag") {}.tint(.orange) }
                    .contextMenu { Button("Copy", systemImage: "doc.on.doc") {}; Button("Remove", systemImage: "trash", role: .destructive) {} }
            }
        }
    }
}

struct Fields: View {
    @State private var text = ""
    @State private var date = Date(timeIntervalSince1970: 1_800_000_000)
    @State private var on = true
    @State private var kind = 0
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            TextField("Rounded", text: $text).textFieldStyle(.roundedBorder)
            SecureField("Secret", text: $text).textFieldStyle(.roundedBorder)
            Toggle("As a button", isOn: $on).toggleStyle(.button)
            Picker("Kind", selection: $kind) { Text("One").tag(0); Text("Two").tag(1) }
            DatePicker("When", selection: $date, displayedComponents: .date).datePickerStyle(.graphical)
            Gauge(value: 0.4) { Text("Gauge") }
            ProgressView(value: 0.4) { Text("Progress") }
            ControlGroup { Button("Less", systemImage: "minus") {}; Button("More", systemImage: "plus") {} }
        }
        .padding()
    }
}

struct SearchAlways: View {
    @State private var text = ""
    var body: some View {
        NavigationStack {
            List(0 ..< 20) { Text("Line \($0)") }
                .navigationTitle("Drawer")
                .searchable(text: $text, placement: .navigationBarDrawer(displayMode: .always), prompt: "Look for")
        }
    }
}

struct Principal: View {
    @State private var kind = 0
    var body: some View {
        NavigationStack {
            List(0 ..< 20) { Text("Line \($0)") }
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .principal) { Picker("Kind", selection: $kind) { Text("One").tag(0); Text("Two").tag(1) }.pickerStyle(.segmented).fixedSize() }
                    ToolbarItem(placement: .topBarTrailing) { Menu("More", systemImage: "ellipsis.circle") { Button("Inside", systemImage: "star") {}; Divider(); Toggle("Checked", isOn: .constant(true)) } }
                    ToolbarItem(placement: .bottomBar) { Text("12 things").font(.caption) }
                }
        }
    }
}

struct LargeTitle: View {
    @State private var on = true
    var body: some View {
        NavigationStack {
            List {
                Section("Section one") {
                    Text("Row one")
                    Toggle("Switch on", isOn: $on)
                    NavigationLink("Link one") { Text("There") }
                    Label("Labelled", systemImage: "star")
                }
                Section {
                    LabeledContent("Name", value: "Value")
                    Button("Button row") {}
                } header: { Text("Section two") } footer: { Text("Footer two") }
                Section { Text("Row last") }
            }
            .navigationTitle("Large title")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { EditButton() }
                ToolbarItem(placement: .topBarTrailing) { Button("Add", systemImage: "plus") {} }
            }
        }
    }
}

struct Pushed: View {
    @State private var path = [1]
    var body: some View {
        NavigationStack(path: $path) {
            List { Text("Root row") }
                .navigationTitle("Root")
                .navigationDestination(for: Int.self) { _ in
                    List { Text("Pushed row") }
                        .navigationTitle("Pushed title")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar { Button("Save") {} }
                }
        }
    }
}

struct ManyButtons: View {
    var body: some View {
        NavigationStack {
            Text("Middle")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.yellow.opacity(0.3))
                .navigationTitle("Bar title")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") {} }
                    ToolbarItemGroup(placement: .topBarTrailing) {
                        Button("Share", systemImage: "square.and.arrow.up") {}
                        Button("Like", systemImage: "heart") {}
                    }
                    ToolbarSpacer(.fixed, placement: .topBarTrailing)
                    ToolbarItem(placement: .confirmationAction) { Button("Done", systemImage: "checkmark") {} }
                }
        }
    }
}

struct Tabs: View {
    var body: some View {
        TabView {
            Tab("First", systemImage: "house") { List(0 ..< 30) { Text("Line \($0)") } }
            Tab("Second", systemImage: "star") { Text("Two") }.badge(3)
            Tab("Third", systemImage: "gearshape") { Text("Three") }
        }
    }
}

struct TabsWithSearch: View {
    @State private var text = ""
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") { Text("One") }
            Tab("Stars", systemImage: "star") { Text("Two") }
            Tab("Box", systemImage: "tray") { Text("Three") }
            Tab("People", systemImage: "person") { Text("Four") }
            Tab(role: .search) { NavigationStack { Text("Found") }.searchable(text: $text) }
        }
        .tabViewBottomAccessory { Text("Accessory") }
    }
}

struct Buttons: View {
    var body: some View {
        VStack(spacing: 16) {
            Button("Automatic") {}
            Button("Borderless") {}.buttonStyle(.borderless)
            Button("Bordered") {}.buttonStyle(.bordered)
            Button("Prominent") {}.buttonStyle(.borderedProminent)
            Button("Glass") {}.buttonStyle(.glass)
            Button("Glass prominent") {}.buttonStyle(.glassProminent)
            Button("Tinted", systemImage: "star") {}.buttonStyle(.glassProminent).tint(.orange)
            Button("Star", systemImage: "star") {}.labelStyle(.iconOnly).buttonStyle(.glass).buttonBorderShape(.circle)
            Button("Rounded") {}.buttonStyle(.borderedProminent).buttonBorderShape(.roundedRectangle)
            Button("Radius") {}.buttonStyle(.borderedProminent).buttonBorderShape(.roundedRectangle(radius: 4))
            Button("Away", role: .destructive) {}.buttonStyle(.bordered)
            Button("Disabled") {}.buttonStyle(.borderedProminent).disabled(true)
        }
    }
}

struct Sizes: View {
    private let sizes: [(String, ControlSize)] = [("mini", .mini), ("small", .small), ("regular", .regular), ("large", .large), ("extra", .extraLarge)]
    var body: some View {
        VStack(spacing: 14) {
            ForEach(sizes, id: \.0) { name, size in
                HStack {
                    Button("B \(name)") {}.buttonStyle(.bordered)
                    Button("P \(name)") {}.buttonStyle(.borderedProminent)
                    Button("G \(name)") {}.buttonStyle(.glass)
                }
                .controlSize(size)
            }
            Button {} label: { Text("Wide").frame(maxWidth: .infinity) }.buttonStyle(.glassProminent).controlSize(.large).padding()
        }
        .lineLimit(1)
    }
}

struct Controls: View {
    @State private var on = true
    @State private var off = false
    @State private var value = 0.4
    @State private var count = 2
    @State private var choice = 1
    @State private var text = ""
    @State private var date = Date(timeIntervalSince1970: 1_700_000_000)
    var body: some View {
        VStack(spacing: 18) {
            Toggle("On", isOn: $on)
            Toggle("Off", isOn: $off)
            Toggle("Pressed in", isOn: $on).toggleStyle(.button)
            Slider(value: $value)
            Slider(value: $value, in: 0 ... 1, step: 0.25)
            Stepper("Count \(count)", value: $count)
            Picker("Segments", selection: $choice) { Text("One").tag(1); Text("Two").tag(2); Text("Three").tag(3) }.pickerStyle(.segmented)
            Picker("Menu", selection: $choice) { Text("One").tag(1); Text("Two").tag(2) }
            DatePicker("Day", selection: $date)
            TextField("Rounded field", text: $text).textFieldStyle(.roundedBorder)
            ProgressView(value: 0.3)
            Gauge(value: 0.3) { Text("Gauge") }
        }
        .padding(.horizontal, 40)
    }
}

struct Glass: View {
    var body: some View {
        VStack(spacing: 24) {
            Text("Regular").padding().glassEffect()
            Text("Clear").padding().glassEffect(.clear)
            Text("Tinted").padding().glassEffect(.regular.tint(.orange))
            Text("In a rectangle").padding().glassEffect(in: .rect(cornerRadius: 16))
            Text("Interactive").padding().glassEffect(.regular.interactive())
            GlassEffectContainer(spacing: 20) {
                HStack(spacing: 10) {
                    Image(systemName: "star").frame(width: 50, height: 50).glassEffect()
                    Image(systemName: "heart").frame(width: 50, height: 50).glassEffect()
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { HStack(spacing: 0) { Color.white; Color.gray; Color.black; Color.blue; Color.yellow }.ignoresSafeArea() }
    }
}

struct Searched: View {
    @State private var text = ""
    var body: some View {
        NavigationStack {
            List(0 ..< 30) { Text("Found \($0)") }
                .navigationTitle("Searched")
                .searchable(text: $text, prompt: "Look for")
        }
    }
}

struct HalfSheet: View {
    @State private var shown = true
    var body: some View {
        Text("Under").frame(maxWidth: .infinity, maxHeight: .infinity).background(.yellow)
            .sheet(isPresented: $shown) {
                VStack { Text("Half a sheet"); Button("Close half") { shown = false } }
                    .presentationDetents([.medium]).presentationDragIndicator(.visible)
            }
    }
}

struct WholeSheet: View {
    @State private var shown = true
    var body: some View {
        Text("Under").frame(maxWidth: .infinity, maxHeight: .infinity).background(.yellow)
            .sheet(isPresented: $shown) {
                NavigationStack {
                    Form { Text("In a form") }
                        .navigationTitle("Whole sheet")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) { Button("Close whole", role: .close) { shown = false } }
                            ToolbarItem(placement: .confirmationAction) { Button("Confirm", role: .confirm) {} }
                        }
                }
            }
    }
}

struct Asked: View {
    @State private var shown = true
    var body: some View {
        Text("Under").frame(maxWidth: .infinity, maxHeight: .infinity).background(.yellow)
            .alert("Alert title", isPresented: $shown) {
                Button("Keep") {}
                Button("Erase", role: .destructive) {}
                Button("Cancel", role: .cancel) {}
            } message: { Text("What the alert says.") }
    }
}

struct Chosen: View {
    @State private var shown = false
    var body: some View {
        VStack(spacing: 300) {
            Menu("Open menu") {
                Button("First choice", systemImage: "star") {}
                Button("Second choice") {}
                Divider()
                Button("Erase it", systemImage: "trash", role: .destructive) {}
            }
            Button("Open dialog") { shown = true }
                .confirmationDialog("Dialog title", isPresented: $shown, titleVisibility: .visible) {
                    Button("Do it") {}
                    Button("Erase", role: .destructive) {}
                }
        }
    }
}

struct FormPage: View {
    @State private var text = ""
    @State private var on = true
    @State private var choice = 1
    @State private var date = Date(timeIntervalSince1970: 1_700_000_000)
    var body: some View {
        NavigationStack {
            Form {
                Section("Fields") { TextField("A field", text: $text); SecureField("A secret", text: $text) }
                Section("Choices") {
                    Toggle("Switched", isOn: $on)
                    Picker("Picked", selection: $choice) { Text("One").tag(1); Text("Two").tag(2) }
                    Picker("Pushed to", selection: $choice) { Text("One").tag(1); Text("Two").tag(2) }.pickerStyle(.navigationLink)
                    DatePicker("Day", selection: $date, displayedComponents: .date)
                    Stepper("Step", value: $choice)
                }
                Section { Button("Send") {} }
            }
            .navigationTitle("Form title")
        }
    }
}

struct PlainList: View {
    var body: some View {
        NavigationStack {
            List {
                Section("Head one") { Text("Plain one"); NavigationLink("Plain link") { Text("There") } }
                Section("Head two") { Text("Plain two") }
            }
            .listStyle(.plain)
            .navigationTitle("Plain title")
        }
    }
}

struct BottomBar: View {
    var body: some View {
        NavigationStack {
            List(0 ..< 30) { Text("Under \($0)") }
                .navigationTitle("Bottom")
                .navigationSubtitle("A subtitle")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItemGroup(placement: .bottomBar) {
                        Button("Bin", systemImage: "trash") {}
                        Spacer()
                        Button("Write", systemImage: "square.and.pencil") {}
                    }
                }
        }
    }
}

struct Shapes: View {
    var body: some View {
        VStack(spacing: 20) {
            ConcentricRectangle().fill(.blue).frame(width: 200, height: 80)
            ConcentricRectangle(corners: .concentric(minimum: 12)).fill(.green).frame(width: 200, height: 80)
            GroupBox("Group box") { Text("In the box") }
            Text("Body text in iOS 26").font(.body)
            Text("Large title").font(.largeTitle)
            Text("Headline").font(.headline)
            ContentUnavailableView("Nothing", systemImage: "tray", description: Text("There is nothing here."))
        }
        .padding()
    }
}

struct Scrolled: View {
    var body: some View {
        NavigationStack {
            ScrollViewReader { reader in
                List(0 ..< 60) { Text("Scrolled \($0)").id($0) }
                    .onAppear { reader.scrollTo(30, anchor: .top) }
            }
            .navigationTitle("Scrolled title")
            .toolbar { Button("Add", systemImage: "plus") {} }
        }
    }
}

/// In this order, six across: every colour by a name of its own, a swatch 40 points square.
struct Colors: View {
    private let all: [Color] = [
        .red, .orange, .yellow, .green, .mint, .teal, .cyan, .blue, .indigo, .purple, .pink, .brown, .gray,
        Color(.systemGray), Color(.systemGray2), Color(.systemGray3), Color(.systemGray4), Color(.systemGray5), Color(.systemGray6),
        Color(.label), Color(.secondaryLabel), Color(.tertiaryLabel), Color(.quaternaryLabel), Color(.placeholderText),
        Color(.separator), Color(.opaqueSeparator), Color(.link),
        Color(.systemFill), Color(.secondarySystemFill), Color(.tertiarySystemFill), Color(.quaternarySystemFill),
        Color(.systemBackground), Color(.secondarySystemBackground), Color(.tertiarySystemBackground),
        Color(.systemGroupedBackground), Color(.secondarySystemGroupedBackground), Color(.tertiarySystemGroupedBackground),
    ]
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(40), spacing: 10), count: 6), spacing: 10) {
            ForEach(all.indices, id: \.self) { i in Rectangle().fill(all[i]).frame(width: 40, height: 40).accessibilityLabel("Color \(i)").accessibilityElement() }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background)
    }
}

struct MixedBar: View {
    var body: some View {
        NavigationStack {
            List { Text("Row") }
                .navigationTitle("Mixed")
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) { Menu("Menu") { Button("Inside") {} } }
                    ToolbarItem(placement: .topBarLeading) { Text("Words") }
                    ToolbarItem(placement: .topBarTrailing) { Button("Text") {} }
                    ToolbarItem(placement: .topBarTrailing) { Button {} label: { Image(systemName: "gear") } }
                    ToolbarItem(placement: .topBarTrailing) { Button("Loud") {}.buttonStyle(.borderedProminent) }
                }
        }
    }
}

struct TabsOverStack: View {
    var body: some View {
        TabView {
            NavigationStack {
                ScrollView { VStack { ForEach(0 ..< 30) { Text("Scroll \($0)").frame(height: 40) } }.frame(maxWidth: .infinity) }
                    .navigationTitle("Stacked")
                    .toolbar { Button("Add", systemImage: "plus") {} }
            }
            .tabItem { Label("Long name of a tab", systemImage: "house") }
            Text("Two").tabItem { Image(systemName: "star") }
        }
    }
}

struct TallRows: View {
    var body: some View {
        List {
            Section {
                VStack(alignment: .leading) { Text("Two lines"); Text("The second").font(.caption) }
                VStack(alignment: .leading) { Text("Three lines"); Text("The second"); Text("The third") }
                HStack { Image(systemName: "star").frame(width: 60, height: 60); Text("Sixty") }
                Text("Own insets").listRowInsets(EdgeInsets())
                Rectangle().fill(.blue).frame(height: 30)
                Rectangle().fill(.blue).frame(height: 40)
                Rectangle().fill(.blue).frame(height: 50)
            } footer: { Text("A footer") }
            Section("After a footer") { Text("Below") }
            Section("Header only") { Text("Below it") }
            Section { Text("No header") }
            Section { Text("Nor this") } header: { Text("prominent") }.headerProminence(.increased)
        }
    }
}

struct GroupedList: View {
    var body: some View {
        List {
            Section("Grouped one") { Text("Edge to edge"); Text("And so on") }
            Section("Grouped two") { Text("Edge again") }
        }
        .listStyle(.grouped)
    }
}

struct ButtonRows: View {
    @State private var text = "Text"
    var body: some View {
        List {
            Button("Prominent row") {}.buttonStyle(.borderedProminent)
            TextField("Field", text: $text)
            TextEditor(text: $text).frame(height: 80)
            Picker("Pick", selection: $text) { Text("Text").tag("Text"); Text("Other").tag("Other") }.pickerStyle(.segmented)
            Picker("Inline", selection: $text) { Text("Text").tag("Text"); Text("Other").tag("Other") }.pickerStyle(.inline)
            DisclosureGroup("Disclosed", isExpanded: .constant(true)) { Text("Held") }
            ProgressView()
            Slider(value: .constant(0.5))
        }
    }
}

struct LeadingAfterBack: View {
    @State private var path = [1]
    var body: some View {
        NavigationStack(path: $path) {
            Text("Root").navigationTitle("Root").navigationDestination(for: Int.self) { _ in
                ScrollView { Text("Deep").frame(height: 1200) }
                    .navigationTitle("Large pushed")
                    .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Extra") {} } }
            }
        }
    }
}

struct SheetList: View {
    @State private var shown = true
    var body: some View {
        Text("Under").frame(maxWidth: .infinity, maxHeight: .infinity).background(.yellow)
            .sheet(isPresented: $shown) {
                NavigationStack { List { Text("Sheet row") }.navigationTitle("Large in sheet").toolbar { Button("Done") {} } }
            }
    }
}

struct Confirming: View {
    var isInSheet = false
    var isDisabled = false
    var hasTint = false
    @State private var shown = true
    var body: some View {
        if isInSheet {
            Text("Under").frame(maxWidth: .infinity, maxHeight: .infinity).background(.yellow).sheet(isPresented: $shown) { page }
        } else {
            page.tint(hasTint ? Color.purple : Color?.none)
        }
    }
    private var page: some View {
        NavigationStack {
            Text("Confirmed in words").frame(maxWidth: .infinity, maxHeight: .infinity).background(.green.opacity(0.2))
                .navigationTitle("Confirming")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") {} }
                    ToolbarItem(placement: .confirmationAction) { Button("Create") {}.disabled(isDisabled) }
                }
        }
    }
}

/// What a sheet given its own ground lets through: of the page under it, and of its own.
struct SheetGround: View {
    var ground: AnyView?
    var style: AnyShapeStyle?
    var isLow = false
    @State private var shown = true
    var body: some View {
        VStack(spacing: 0) { Color.yellow; Color.black; Color.white; Color.blue }.ignoresSafeArea()
            .sheet(isPresented: $shown) {
                let text = Text("On its own ground").presentationDetents(isLow ? [.medium] : [.large])
                if let style { text.presentationBackground(style) } else { text.presentationBackground { ground } }
            }
    }
}

struct OnKeyboard: View {
    var isNumber = false
    var isText = false
    @State private var text = ""
    @FocusState private var isFocused: Bool
    var body: some View {
        NavigationStack {
            Form {
                TextField("Typed here", text: $text).keyboardType(isNumber ? .decimalPad : .default).submitLabel(.next).focused($isFocused)
                ForEach(0 ..< 12) { Text("Row \($0)") }
            }
            .navigationTitle("Keyboard").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    if isText {
                        Button("Clear") {}
                        Spacer()
                        Button("Done") {}
                    } else {
                        Spacer()
                        Button("Before", systemImage: "arrow.backward") {}
                        Button("After", systemImage: "arrow.forward") {}
                        Button("Done", systemImage: "checkmark") {}
                    }
                }
            }
        }
        .onAppear { isFocused = true }
    }
}

struct Editors: View {
    @State private var text = "Notes"
    var body: some View {
        Form {
            Section { HStack { TextEditor(text: $text) } } footer: { Text("A footer under an editor in a row") }
            Section { TextEditor(text: $text) } footer: { Text("A footer under an editor alone") }
            Section { HStack { TextEditor(text: $text) }.padding(.leading, -4) } footer: { Text("A footer under an editor moved") }
            Section { Text("Above"); TextField("Field", text: $text, axis: .vertical); Text("Below") }
        }
    }
}

/// What the phone keeps clear, and its size classes, said in words.
struct Turned: View {
    @Environment(\.horizontalSizeClass) private var horizontal
    @Environment(\.verticalSizeClass) private var vertical
    var body: some View {
        GeometryReader { proxy in
            let inset = proxy.safeAreaInsets
            VStack {
                Text("size \(proxy.size.width) \(proxy.size.height)")
                Text("insets \(inset.top) \(inset.leading) \(inset.bottom) \(inset.trailing)")
                Text("classes \(horizontal == .regular ? "regular" : "compact") \(vertical == .regular ? "regular" : "compact")")
            }
        }
    }
}

/// Gradients on words in a list's rows, a frame as large as its container there, and words of no size.
private struct GradientsInRows: View {
    private let colors = LinearGradient(stops: [.init(color: .green, location: 0), .init(color: .blue, location: 0.5), .init(color: .purple, location: 1)], startPoint: .leading, endPoint: .trailing)

    var body: some View {
        List {
            VStack(alignment: .leading) {
                HStack(alignment: .lastTextBaseline) {
                    Text("New in version \("1.5")")
                    Image(systemName: "star.fill")
                }
                .font(.subheadline)
                .foregroundStyle(colors)
                Text("Under it").font(.headline)
            }
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(.red).containerRelativeFrame([.horizontal, .vertical]) { length, _ in length - 1 })
            Text("Alone in its row").foregroundStyle(colors)
            Text("Half as wide as its container").containerRelativeFrame(.horizontal) { length, _ in length / 2 }.background(.yellow)
            Text("Of no size").font(.system(size: 0))
            Text("Of a negative size").font(.system(size: -4))
        }
    }
}

/// Meshes: of points moved from their places, of colours that are not smoothed, with a colour behind, and between other colours.
private struct Meshes: View {
    private let points: [SIMD2<Float>] = [[0, 0], [0.5, 0], [1, 0], [0, 0.5], [0.8, 0.3], [1, 0.5], [0, 1], [0.5, 1], [1, 1]]
    private let colors: [Color] = [.red, .purple, .indigo, .orange, .white, .blue, .yellow, .green, .mint]

    var body: some View {
        VStack(spacing: 8) {
            MeshGradient(width: 3, height: 3, points: points, colors: colors)
            MeshGradient(width: 3, height: 3, points: points, colors: colors, smoothsColors: false)
            MeshGradient(width: 2, height: 2, points: [[0.2, 0.1], [0.9, 0.3], [0.1, 0.8], [0.8, 0.9]], colors: [.red, .blue, .yellow, .green], background: .gray)
            MeshGradient(width: 2, height: 2, points: [[0, 0], [1, 0], [0, 1], [1, 1]], colors: [.red, .blue, .yellow, .green], colorSpace: .perceptual)
        }
        .padding()
    }
}
