// What the twelfth unseen batch raised, asked of iOS: where a form row's menu opens, short or longer than the window, by
// where the row is and where it is touched (CheckSplit); the margins of a list narrower than the window, and what an empty
// one takes beside other views (SwiftDataDemo); the button which clears a field (dots-ios).
import SwiftUI
import UIKit

@main
struct TwelfthsApp: App {
    init() { UITextField.appearance().clearButtonMode = .whileEditing }
    var body: some Scene { WindowGroup { Pages() } }
}

struct Pages: View {
    @State private var page = 0
    var body: some View {
        Group {
            switch page {
            case 0: FormMenus()
            case 1: PlainMenus()
            case 2: Padded(inset: 8)
            case 3: Padded(inset: 16)
            case 4: Padded(inset: 24)
            case 5: Padded(inset: 40)
            case 6: Sized(widths: [200, 300, 340])
            case 7: Sized(widths: [360, 380, 402])
            case 8: Empty(kind: 0)
            case 9: Empty(kind: 1)
            case 10: Empty(kind: 2)
            case 11: Empty(kind: 3)
            case 12: Empty(kind: 4)
            case 13: Empty(kind: 5)
            default: Fields()
            }
        }
        .overlay(alignment: .bottomTrailing) { Button("Next") { page += 1 }.font(.caption2).offset(x: -6, y: 20) }
    }
}

struct FormMenus: View {
    @State private var a = 4
    @State private var b = 1
    @State private var c = 1
    @State private var d = 4
    var body: some View {
        Form {
            Section { Picker("Long high", selection: $a) { ForEach(2 ..< 100) { Text("\($0) people").tag($0) } } }
            Section { Picker("Short high", selection: $b) { ForEach(1 ..< 5) { Text("Choice \($0)").tag($0) } } }
            Section { ForEach(0 ..< 6) { Text("Row \($0)") } }
            Section { Picker("Short low", selection: $c) { ForEach(1 ..< 5) { Text("Choice \($0)").tag($0) } } }
            Section { Picker("Long low", selection: $d) { ForEach(2 ..< 100) { Text("\($0) people").tag($0) } } }
        }
    }
}

struct PlainMenus: View {
    @State private var a = 4
    @State private var b = 4
    var body: some View {
        VStack {
            HStack { Picker("Up", selection: $a) { ForEach(2 ..< 60) { Text("Up \($0)").tag($0) } }.pickerStyle(.menu); Spacer() }
            Spacer()
            HStack { Spacer(); Picker("Down", selection: $b) { ForEach(2 ..< 60) { Text("Down \($0)").tag($0) } }.pickerStyle(.menu) }
        }
        .padding(.horizontal, 30)
    }
}

struct Padded: View {
    var inset: CGFloat
    var body: some View {
        VStack {
            Text("Above \(Int(inset))")
            List { Text("First"); HStack { Text("Second"); Spacer(); Text("end") } }
            Text("Below")
        }
        .padding(inset)
    }
}

struct Sized: View {
    var widths: [CGFloat]
    var body: some View {
        VStack {
            ForEach(widths, id: \.self) { w in
                Text("Width \(Int(w))")
                List { Text("Row \(Int(w))"); HStack { Text("Left \(Int(w))"); Spacer(); Text("end \(Int(w))") } }
                    .frame(width: w, height: 190)
            }
        }
    }
}

struct Thing: Identifiable { var id: Int }

struct Empty: View {
    var kind: Int
    @State private var things: [Thing] = []
    var body: some View {
        VStack {
            Text("Above \(kind)")
            switch kind {
            case 0: List(things) { Text("\($0.id)") }
            case 1: List { ForEach(things) { Text("\($0.id)") } }
            case 2: List { ForEach(things) { Text("\($0.id)") }.onDelete { _ in } }
            case 3: List { Section { ForEach(things) { Text("\($0.id)") } } }
            case 4: List { if things.count > 3 { Text("none") } }
            default: List { ForEach(things) { Text("\($0.id)") } }.listStyle(.plain)
            }
            Text("Below \(kind)")
            Button("Add") { things.append(Thing(id: things.count + 1)) }
        }
        .padding()
    }
}

struct Fields: View {
    @State private var a = ""
    @State private var b = "Given"
    @State private var c = "In a form"
    var body: some View {
        VStack(spacing: 20) {
            TextField("Plain", text: $a)
            TextField("Rounded", text: $b).textFieldStyle(.roundedBorder)
            TextField("Large", text: $a).font(.title).padding().background(Color.gray.opacity(0.2))
            Form { TextField("In form", text: $c) }
        }
        .padding()
    }
}
