// Whether what is presented is in the colour the presenting view is tinted in (EarLiLy's cover, its Done blue in a purple app).
import SwiftUI

@main
struct Tints: App {
    var body: some Scene { WindowGroup { Pages() } }
}

struct Pages: View {
    var body: some View {
        VStack(spacing: 30) {
            Presenter(name: "accent").accentColor(.purple)
            Presenter(name: "tint").tint(.purple)
            NavigationView { Presenter(name: "bar").navigationTitle("Bar").toolbar { Button("Item") {} } }.accentColor(.purple)
        }
    }
}

struct Presenter: View {
    var name: String
    @State private var sheet = false
    @State private var cover = false
    @State private var bare = false
    var body: some View {
        VStack(spacing: 16) {
            Button("\(name) sheet") { sheet = true }
            Button("\(name) cover") { cover = true }
            Button("\(name) bare") { bare = true }
        }
        .sheet(isPresented: $sheet) { NavigationView { Presented() } }
        .fullScreenCover(isPresented: $cover) { NavigationStack { Presented() } }
        .sheet(isPresented: $bare) { Presented() }
    }
}

struct Presented: View {
    @Environment(\.dismiss) private var dismiss
    @State private var isOn = true
    var body: some View {
        VStack(spacing: 24) {
            Button("Close") { dismiss() }
            Button("Filled") {}.buttonStyle(.borderedProminent)
            Toggle("Toggle", isOn: $isOn)
            Text("Accent").foregroundColor(.accentColor)
            Text("Tint").foregroundStyle(.tint)
            ProgressView(value: 0.5)
            NavigationLink("Link") { Text("There") }
        }
        .padding()
        .navigationTitle("Presented")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Cancel") {} }
            ToolbarItem(placement: .navigationBarTrailing) { Button("Done") {} }
        }
    }
}
