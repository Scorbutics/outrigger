import SwiftUI

/// How far outside of what takes it a finger is still taken: by a view with a tap, a button, a small one, between two,
/// and by a clipped picture with room around it in a scrolling grid. The title says what took the last one, and its number.
@main
struct Edges: App {
    @State private var last = "none"
    @State private var count = 0
    private func took(_ name: String) { count += 1; last = "\(name) \(count)" }

    var body: some Scene {
        WindowGroup {
            ZStack(alignment: .topLeading) {
                Color.white
                Text("Took \(last)").position(x: 201, y: 80)
                box(.red).onTapGesture { took("tap") }.position(x: 80, y: 200)
                Button { took("button") } label: { box(.blue) }.position(x: 80, y: 320)
                Color.green.frame(width: 20, height: 20).onTapGesture { took("small") }.position(x: 300, y: 200)
                Button("Go") { took("word") }.position(x: 300, y: 320)
                box(.orange).onTapGesture { took("left") }.position(x: 80, y: 440)
                box(.purple).onTapGesture { took("right") }.position(x: 160, y: 440)
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible())]) {
                        box(.pink)
                            .shadow(radius: 20)
                            .overlay(Text("In"))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .padding(30)
                            .frame(width: 200)
                            .onTapGesture { took("grid") }
                    }
                }
                .frame(width: 200, height: 150)
                .position(x: 100, y: 600)
                box(.brown).padding(30).onTapGesture { took("padded") }.position(x: 300, y: 600)
            }
            .ignoresSafeArea()
        }
    }

    private func box(_ color: Color) -> some View { color.frame(width: 60, height: 60) }
}
