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
        default: Scrolled()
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
