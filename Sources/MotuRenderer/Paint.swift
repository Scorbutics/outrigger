import Foundation
import MotuRaster
@_spi(Headless) import OpenSwiftUI

/// A drawing's items on a surface (MotuRaster's own canvas or Skia), in the order they were drawn.
/// What the engine drew but no surface draws yet (images not from a catalog) is left out of the pixels and listed in
/// `inspect`.
enum Paint {
    static func draw(_ items: [_HeadlessSnapshot.Item], on canvas: any Surface, fonts: FontSource) {
        var rest = items[...]
        while let item = rest.first {
            if let blend = item.blends?.first, item.blur.map({ $0.id > blend.id }) ?? true {
                // What one blend holds is drawn together, in the clips inside it, then blended, in those around it.
                let group = rest.prefix { $0.blends?.first == blend }
                rest.removeFirst(group.count)
                let inside = group.map { item in
                    var item = item
                    item.blends = item.blends.flatMap { $0.count > 1 ? $0.dropFirst().map { inner($0, of: blend.around) } : nil }
                    if let around = item.blur?.around { item.blur?.around = max(0, around - blend.around) }
                    return inner(item, of: blend.around)
                }
                canvas.clipped(to: paths(item.clips.map { Array($0.prefix(blend.around)) })) {
                    canvas.blended(blend.mode) { layer in draw(inside, on: layer, fonts: fonts) }
                }
                continue
            }
            guard let blur = item.blur else {
                rest.removeFirst()
                guard let projection = item.projection else {
                    // One shadow of several things: together they cast it.
                    let casters = item.shadow == nil ? [] : rest.prefix { $0.shadow?.isJoined == true && $0.blends == nil && $0.blur == nil && $0.projection == nil }
                    if !casters.isEmpty {
                        rest.removeFirst(casters.count)
                        canvas.clipped(to: paths(item.clips)) { castTogether([item] + casters, on: canvas, fonts: fonts) }
                        continue
                    }
                    // Those after it in the very same clips are drawn in them too: a gauge is hundreds of strokes in one circle.
                    let with = item.clips?.isEmpty == false ? rest.prefix { $0.clips == item.clips && $0.blends == nil && $0.blur == nil && $0.projection == nil } : []
                    rest.removeFirst(with.count)
                    canvas.clipped(to: paths(item.clips)) {
                        draw(item, on: canvas, fonts: fonts)
                        for next in with { draw(next, on: canvas, fonts: fonts) }
                    }
                    continue
                }
                // Drawn in the clips that are seen in perspective with it, in those that are not.
                canvas.clipped(to: paths(item.clips.map { Array($0.prefix(projection.around)) })) {
                    canvas.projected(by: projection.matrix.map { Double($0) }) {
                        canvas.clipped(to: paths(item.clips.map { Array($0.dropFirst(projection.around)) })) { draw(item, on: canvas, fonts: fonts) }
                    }
                }
                continue
            }
            // What one blur holds is drawn together, in the clips inside it, then blurred, in those around it.
            let group = rest.prefix { $0.blur == blur }
            rest.removeFirst(group.count)
            let inside = group.map { item in
                var item = item
                item.blur = nil
                item.blends = item.blends?.map { inner($0, of: blur.around) }
                return inner(item, of: blur.around)
            }
            canvas.clipped(to: paths(item.clips.map { Array($0.prefix(blur.around)) })) {
                // Where that is: what each item may touch, the blur's own spread aside.
                let reach = inside.map { LiveStream.reach($0, scale: 1) }.reduce(CGRect.null) { $0.union($1) }
                let bounds = reach.isNull ? nil : (Double(reach.minX), Double(reach.minY), Double(reach.width), Double(reach.height))
                canvas.blurred(radius: Double(blur.radius), bounds: bounds) { layer in draw(inside, on: layer, fonts: fonts) }
            }
        }
    }

    /// The item, or a blend, in a drawing whose own clips begin after the first `around`.
    private static func inner(_ item: _HeadlessSnapshot.Item, of around: Int) -> _HeadlessSnapshot.Item {
        var item = item
        if let there = item.projection?.around { item.projection?.around = max(0, there - around) }
        item.clips = item.clips.map { Array($0.dropFirst(around)) }
        return item
    }
    private static func inner(_ blend: _HeadlessSnapshot.Blend, of around: Int) -> _HeadlessSnapshot.Blend {
        var blend = blend
        blend.around = max(0, blend.around - around)
        return blend
    }

    private static func paths(_ clips: [_HeadlessSnapshot.Clip]?) -> [(svg: String, evenOdd: Bool)] {
        (clips ?? []).map { (svg: $0.path, evenOdd: $0.evenOdd ?? false) }
    }

    /// What casts an item's shadow: its shape, opaque, in black.
    private static func caster(of item: _HeadlessSnapshot.Item) -> _HeadlessSnapshot.Item {
        guard var color = item.shadow?.color else { return item }
        (color.red, color.green, color.blue, color.alpha) = (0, 0, 0, 1)
        var caster = item
        caster.shadow = nil
        caster.gradient = nil
        caster.color = color
        caster.glyphs = item.glyphs?.map { run in
            var run = run, black = color
            black.alpha = run.color?.alpha ?? 1
            run.color = black
            return run
        }
        caster.opacity = 1
        return caster
    }

    /// Where the caster draws: its path, else its rect; text, whose glyphs reach past the rect its line measures, half a
    /// line more on every side.
    private static func castingBounds(_ item: _HeadlessSnapshot.Item) -> (x: Double, y: Double, width: Double, height: Double) {
        if let path = item.path { return VectorPath(svg: path, scale: 1).bounds as (Double, Double, Double, Double) }
        let r = item.rect, pad = item.kind == .text ? Double(r.height) / 2 : 0
        return (Double(r.minX) - pad, Double(r.minY) - pad, Double(r.width) + 2 * pad, Double(r.height) + 2 * pad)
    }

    /// The one shadow of several items: they are drawn over one another, each as opaque as it is, and that is blurred once.
    private static func castTogether(_ items: [_HeadlessSnapshot.Item], on canvas: any Surface, fonts: FontSource) {
        guard let shadow = items.first?.shadow else { return }
        var bounds = CGRect.null
        for item in items where item.opacity > 0 {
            let b = castingBounds(item)
            var own = CGRect(x: b.x, y: b.y, width: b.width, height: b.height)
            // No further than the clips it is cast in.
            for clip in shadow.clips ?? [] where clip.evenOdd != true {
                let c = VectorPath(svg: clip.path, scale: 1).bounds
                own = own.intersection(CGRect(x: c.x, y: c.y, width: c.width, height: c.height))
            }
            bounds = bounds.union(own)
        }
        guard !bounds.isNull, bounds.width > 0, bounds.height > 0 else { return }
        canvas.shadow(
            color: rgba(shadow.color), radius: Double(shadow.radius),
            dx: Double(shadow.offset.first ?? 0), dy: Double(shadow.offset.dropFirst().first ?? 0),
            bounds: (Double(bounds.minX), Double(bounds.minY), Double(bounds.width), Double(bounds.height))
        ) { layer in
            for item in items where item.opacity > 0 {
                var one = caster(of: item)
                one.color?.alpha = item.color?.alpha ?? 1
                one.opacity = item.opacity
                layer.clipped(to: paths(item.shadow?.clips)) { draw(one, on: layer, fonts: fonts) }
            }
        }
    }

    private static func draw(_ item: _HeadlessSnapshot.Item, on canvas: any Surface, fonts: FontSource) {
        // (A page under another, at rest, is still listed.)
        guard item.opacity > 0 else { return }
        let r = item.rect
        if let shadow = item.shadow {
            // The caster's shape, as opaque as the caster is, its shadow in the shadow's colour.
            let caster = Self.caster(of: item), bounds = castingBounds(item)
            var color = rgba(shadow.color)
            color.alpha *= Double(item.color?.alpha ?? 1) * Double(item.opacity)
            canvas.shadow(
                color: color, radius: Double(shadow.radius),
                dx: Double(shadow.offset.first ?? 0), dy: Double(shadow.offset.dropFirst().first ?? 0),
                bounds: bounds
            ) { layer in
                // The clips inside the shadow shape what casts it.
                layer.clipped(to: (shadow.clips ?? []).map { (svg: $0.path, evenOdd: $0.evenOdd ?? false) }) { draw(caster, on: layer, fonts: fonts) }
            }
            return
        }
        if let placement = item.placement {
            // Turned or scaled: drawn in its own box, which the surface takes to its place.
            var upright = item
            upright.placement = nil
            upright.frame = [0, 0] + placement.size
            return canvas.placed(by: placement.matrix.map { Double($0) }) { draw(upright, on: canvas, fonts: fonts) }
        }
        switch item.kind {
        case .fill:
            guard let shading = shading(item) else { return }
            let shape: FillShape? = switch item.outline {
            case nil, .rect?: .rect
            case .roundedRect?: .roundedRect(radius: Double(item.cornerRadius ?? 0))
            case .ellipse?: .ellipse
            case .path?: nil
            }
            if let shape {
                canvas.fill(
                    shape, x: Double(r.minX), y: Double(r.minY), width: Double(r.width), height: Double(r.height),
                    shading: shading, opacity: Double(item.opacity)
                )
            } else if let data = item.path {
                canvas.fill(path: data, evenOdd: item.evenOdd ?? false, shading: shading, opacity: Double(item.opacity))
            }
        case .text:
            for g in item.glyphs ?? [] {
                // A narrow or a wide font's: the open font's glyphs, that much wider.
                if let stretch = g.stretch, stretch > 0 {
                    var plain = g
                    plain.stretch = nil
                    var one = item
                    one.glyphs = [plain]
                    let x = Double(r.minX + g.x), s = Double(stretch)
                    canvas.placed(by: [s, 0, 0, 1, x * (1 - s), 0]) { draw(one, on: canvas, fonts: fonts) }
                    continue
                }
                canvas.text(
                    TextRun(
                        x: Double(r.minX + g.x), baseline: Double(r.minY + g.baseline), text: g.text,
                        pointSize: Double(g.pointSize), weight: Double(g.weight), italic: g.italic,
                        color: g.color.map(rgba) ?? .black, file: g.font
                    ),
                    font: fonts, opacity: Double(item.opacity)
                )
            }
        case .image:
            // A catalog image (its file); other images (a CGImage, a UIImage) are not drawn yet.
            guard let file = item.image else { return }
            canvas.image(
                file: file, x: Double(r.minX), y: Double(r.minY), width: Double(r.width), height: Double(r.height),
                tint: item.color.map(rgba), opacity: Double(item.opacity), tone: item.tone, smooth: item.isUnsmoothed != true
            )
        case .backdrop:
            guard let backdrop = item.backdrop else { return }
            canvas.backdrop(
                x: Double(r.minX), y: Double(r.minY), width: Double(r.width), height: Double(r.height),
                blur: Double(backdrop.blur), saturation: Double(backdrop.saturation),
                curve: (backdrop.curve ?? []).map(Double.init), opacity: Double(item.opacity)
            )
        case .other:
            return
        }
    }

    /// What lies under the frame, in the shape the iOS renderer's layer tree has (class, frame,
    /// children): one child per drawn item.
    static func inspect(_ frame: Frame) -> [String: Any] {
        let children: [[String: Any]] = frame.items.map { item in
            var j: [String: Any] = ["class": item.kind.rawValue, "frame": item.frame.map { Double($0) }]
            if item.opacity != 1 { j["opacity"] = Double(item.opacity) }
            if let c = item.color { j["background"] = hex(c) }
            if let g = item.gradient { j["gradient"] = g.kind.rawValue }
            if let o = item.outline { j["outline"] = o.rawValue }
            if let r = item.cornerRadius, r != 0 { j["cornerRadius"] = Double(r) }
            if let t = item.text { j["text"] = t }
            // A system symbol's stand-in: its box is the symbol's, its drawing an open icon's.
            if let s = item.symbol { j["symbol"] = s }
            if let s = item.shadow { j["shadow"] = ["radius": Double(s.radius), "offset": s.offset.map { Double($0) }] }
            if let p = item.projection { j["projection"] = p.matrix.map { Double($0) } }
            if let file = item.image { j["image"] = (file as NSString).lastPathComponent }
            if (item.kind == .image && item.image == nil) || (item.outline == .path && item.path == nil) { j["drawn"] = false }
            return j
        }
        return [
            "class": "HeadlessSnapshot",
            "frame": [0, 0, Double(frame.size.width), Double(frame.size.height)],
            "children": children,
        ]
    }

    /// What colours a fill: its gradient, else its colour.
    private static func shading(_ item: _HeadlessSnapshot.Item) -> Shading? {
        if let g = item.gradient {
            let stops = g.stops.map { Shading.Stop(location: Double($0.location), color: rgba($0.color)) }
            func point(_ p: [CGFloat]?) -> VectorPath.Point {
                VectorPath.Point(x: Double(p?.first ?? 0), y: Double(p?.dropFirst().first ?? 0))
            }
            switch g.kind {
            case .linear:
                return .linear(start: point(g.start), end: point(g.end), stops: stops)
            case .radial:
                return .radial(
                    center: point(g.center), startRadius: Double(g.startRadius ?? 0), endRadius: Double(g.endRadius ?? 0),
                    aspect: Double(g.aspect ?? 1), stops: stops
                )
            case .angular:
                return .angular(
                    center: point(g.center), startAngle: Double(g.startAngle ?? 0), endAngle: Double(g.endAngle ?? 0),
                    stops: stops
                )
            case .mesh:
                guard let mesh = g.mesh else { return nil }
                return .mesh(matrix: mesh.matrix.map { Double($0) }, columns: mesh.columns, rows: mesh.rows, colors: mesh.colors)
            }
        }
        return item.color.map { .solid(rgba($0)) }
    }

    private static func rgba(_ c: _HeadlessSnapshot.RGBA) -> RGBA {
        RGBA(red: Double(c.red), green: Double(c.green), blue: Double(c.blue), alpha: Double(c.alpha))
    }

    private static func hex(_ c: _HeadlessSnapshot.RGBA) -> String {
        "#" + [c.red, c.green, c.blue, c.alpha].map { String(format: "%02x", Int((max(0, min(1, $0)) * 255).rounded())) }.joined()
    }
}
