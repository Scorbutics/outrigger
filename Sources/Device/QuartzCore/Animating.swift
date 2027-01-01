// The animations added to layers, as Apple's documentation of CAMediaTiming describes them: each has a time of its own,
// worked out from its layer's (beginTime, speed, timeOffset), which repeats, goes back and is held or not past its ends;
// a group gives its animations its own time; a basic animation goes from a value to another, one of key frames from each
// to the next. What a layer shows is its values with those of its animations over them, at the time it is drawn. An
// animation that ends says so to its delegate, and is removed unless it is told to stay.
//   WIP: additive and cumulative ones, springs (they go as an ease would), calculation modes other than linear and
//   discrete, and transitions; a value of the app's own (its key not one of Core Animation's) is not shown.
import AppleStubs
import Foundation
import MotuCoreGraphics

/// An animation in a layer: the time it was added at is the one it begins at, unless it says another.
private final class Added {
    let key: String, animation: CAAnimation, at: CFTimeInterval
    var timer: Timer?
    init(key: String, animation: CAAnimation, at: CFTimeInterval) { self.key = key; self.animation = animation; self.at = at }
}

extension CALayer {
    private var motuAdded: [Added] { (_stubValues.stored("CALayer.animations") as? [Added]) ?? [] }

    /// Whether it, or one in it, has an animation which moves.
    public var motuIsAnimating: Bool {
        speed != 0 && !isHidden && (!motuAdded.isEmpty || (mask?.motuIsAnimating ?? false) || (sublayers ?? []).contains { $0.motuIsAnimating })
    }

    static let motuNow = { ProcessInfo.processInfo.systemUptime }

    /// The time of this layer when its superlayers' is the clock's.
    func motuTime(_ clock: CFTimeInterval) -> CFTimeInterval {
        ((superlayer?.motuTime(clock) ?? clock) - beginTime) * Double(speed) + timeOffset
    }

    func motuClock(_ time: CFTimeInterval) -> CFTimeInterval {
        let own = speed == 0 ? beginTime : (time - timeOffset) / Double(speed) + beginTime
        return superlayer?.motuClock(own) ?? own
    }

    func motuAdd(_ animation: CAAnimation, forKey key: String?) {
        let key = key ?? "motu.\(ObjectIdentifier(animation))"
        motuRemove(key, finished: false)
        let added = Added(key: key, animation: animation, at: motuTime(Self.motuNow()))
        _stubValues.set("CALayer.animations", motuAdded + [added])
        animation.delegate?.animationDidStart(animation)
        let length = animation.motuLength(or: 0.25) / max(0.0001, abs(Double(animation.speed)))
        guard length.isFinite, speed > 0, animation.delegate != nil || animation.isRemovedOnCompletion else { return }
        nonisolated(unsafe) let layer = self
        let timer = Timer(timeInterval: max(0.001, length / Double(speed) + max(0, animation.beginTime - added.at)), repeats: false) { [weak added] _ in
            guard let added, layer.motuAdded.contains(where: { $0 === added }) else { return }
            if added.animation.isRemovedOnCompletion { layer.motuRemove(added.key, finished: true) }
            else { added.animation.delegate?.animationDidStop(added.animation, finished: true) }
        }
        added.timer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    func motuRemove(_ key: String?, finished: Bool) {
        let gone = motuAdded.filter { key == nil || $0.key == key }
        guard !gone.isEmpty else { return }
        _stubValues.set("CALayer.animations", motuAdded.filter { added in !gone.contains { $0 === added } })
        for added in gone { added.timer?.invalidate(); added.animation.delegate?.animationDidStop(added.animation, finished: finished) }
    }

    var motuAnimationKeys: [String]? { motuAdded.isEmpty ? nil : motuAdded.map(\.key) }
    func motuAnimation(_ key: String) -> CAAnimation? { motuAdded.first { $0.key == key }?.animation }

    /// What it and what is in it asked to do before they are drawn: to place their sublayers, and to display.
    public func motuPrepare() {
        motuLayOut()
        motuDisplay()
    }

    func motuLayOut() {
        for _ in 0 ..< 4 {
            let size = bounds.size, count = (sublayers ?? []).count
            let asked = (_stubValues.stored("CALayer.needsLayout") as? Bool) ?? true
            guard asked || (_stubValues.stored("CALayer.laidOut") as? CGRect) != CGRect(x: CGFloat(count), y: 0, width: size.width, height: size.height) else { break }
            _stubValues.set("CALayer.needsLayout", false)
            _stubValues.set("CALayer.laidOut", CGRect(x: CGFloat(count), y: 0, width: size.width, height: size.height))
            layoutSublayers()
        }
        mask?.motuLayOut()
        for layer in sublayers ?? [] { layer.motuLayOut() }
    }

    private func motuDisplay() {
        if (_stubValues.stored("CALayer.needsDisplay") as? Bool) ?? true {
            _stubValues.set("CALayer.needsDisplay", false)
            display()
        }
        mask?.motuDisplay()
        for layer in sublayers ?? [] { layer.motuDisplay() }
    }

    /// Does what is asked with the values its animations give it now, then has its own again.
    func motuShown(_ body: () -> Void) {
        let added = motuAdded
        guard !added.isEmpty else { body(); return }
        let time = motuTime(Self.motuNow())
        var kept: [(String, Any?)] = []
        func put(_ name: String, _ value: Any) {
            let key = Self.motuKey(name)
            if !kept.contains(where: { $0.0 == key }) { kept.append((key, _stubValues.stored(key))) }
            _stubValues.set(key, value)
        }
        for a in added { a.animation.motuApply(at: time, begun: a.animation.beginTime == 0 ? a.at : a.animation.beginTime, length: 0.25) { self.motuSet($0, $1, put) } }
        body()
        for (key, value) in kept { _stubValues.set(key, value ?? NSNull()) }
    }

    /// Where a property's value is kept.
    private static func motuKey(_ name: String) -> String {
        (["path", "fillColor", "strokeColor", "lineWidth", "strokeStart", "strokeEnd", "lineDashPhase", "lineDashPattern", "miterLimit"].contains(name) ? "CAShapeLayer."
            : ["colors", "locations", "startPoint", "endPoint"].contains(name) ? "CAGradientLayer." : ["fontSize", "foregroundColor"].contains(name) ? "CATextLayer." : "CALayer.") + name
    }

    /// What is under a name: a property's value, or one an app put there (a layer keeps any).
    public func value(forKey key: String) -> Any? {
        switch key {
        case "position": position
        case "bounds": bounds
        case "frame": frame
        case "anchorPoint": anchorPoint
        case "transform": transform
        case "opacity": NSNumber(value: opacity)
        case "hidden", "isHidden": NSNumber(value: isHidden)
        case "cornerRadius": NSNumber(value: Double(cornerRadius))
        case "borderWidth": NSNumber(value: Double(borderWidth))
        case "zPosition": NSNumber(value: Double(zPosition))
        case "backgroundColor": backgroundColor
        case "borderColor": borderColor
        case "shadowColor": shadowColor
        case "shadowOffset": shadowOffset
        case "shadowOpacity": NSNumber(value: shadowOpacity)
        case "shadowRadius": NSNumber(value: Double(shadowRadius))
        case "lineWidth": (self as? CAShapeLayer).map { NSNumber(value: Double($0.lineWidth)) }
        case "strokeStart": (self as? CAShapeLayer).map { NSNumber(value: Double($0.strokeStart)) }
        case "strokeEnd": (self as? CAShapeLayer).map { NSNumber(value: Double($0.strokeEnd)) }
        default: _stubValues.stored(Self.motuKey(key)).flatMap { $0 is NSNull ? nil : $0 }
        }
    }
    public func value(forKeyPath keyPath: String) -> Any? { value(forKey: keyPath) }
    public func setValue(_ value: Any?, forKey key: String) { setValue(value, forKeyPath: key) }
    public func setValue(_ value: Any?, forKeyPath keyPath: String) {
        if keyPath == "frame", let value = value as? CGRect { frame = value; return }
        guard let value else { _stubValues.set(Self.motuKey(keyPath), NSNull()); return }
        motuSet(keyPath, value) { _stubValues.set(Self.motuKey($0), $1) }
    }

    /// A value by its key path: a property of the layer's, or a part of one.
    private func motuSet(_ path: String, _ value: Any, _ put: (String, Any) -> Void) {
        let parts = path.split(separator: ".").map(String.init)
        guard let name = parts.first else { return }
        let number = Mixed.number(value)
        switch (name, parts.dropFirst().joined(separator: ".")) {
        case ("transform", ""): if let t = value as? CATransform3D { put(name, t) }
        case let ("transform", part):
            var p = Parts(transform.motuAffine)
            switch part {
            case "scale": if let number { p.scale = CGSize(width: number, height: number) }
            case "scale.x": if let number { p.scale.width = number }
            case "scale.y": if let number { p.scale.height = number }
            case "rotation", "rotation.z": if let number { p.rotation = number }
            case "rotation.x": if let number { p.scale.height *= cos(number) }
            case "rotation.y": if let number { p.scale.width *= cos(number) }
            case "translation": if let size = value as? CGSize { p.move = size } else if let at = value as? CGPoint { p.move = CGSize(width: at.x, height: at.y) }
            case "translation.x": if let number { p.move.width = number }
            case "translation.y": if let number { p.move.height = number }
            default: return
            }
            put(name, CATransform3D.motu(p.transform))
        case ("position", "x"): if let number { put(name, CGPoint(x: number, y: position.y)) }
        case ("position", "y"): if let number { put(name, CGPoint(x: position.x, y: number)) }
        case ("bounds", "size"): if let size = value as? CGSize { put(name, CGRect(origin: bounds.origin, size: size)) }
        case ("bounds", "size.width"): if let number { put(name, CGRect(origin: bounds.origin, size: CGSize(width: number, height: bounds.height))) }
        case ("bounds", "size.height"): if let number { put(name, CGRect(origin: bounds.origin, size: CGSize(width: bounds.width, height: number))) }
        case ("opacity", ""), ("shadowOpacity", ""): if let number { put(name, Float(number)) }
        case ("isHidden", ""), ("hidden", ""): if let number { put("isHidden", number != 0) }
        case ("masksToBounds", ""): if let number { put(name, number != 0) }
        case ("colors", ""), ("locations", ""): put(name, value)
        case (_, ""): put(name, number ?? value)
        default: return
        }
    }

    /// What a transform is made of: a size, a turn and a move, in that order.
    private struct Parts {
        var scale: CGSize, rotation: CGFloat, move: CGSize
        init(_ t: CGAffineTransform) {
            let x = hypot(t.a, t.b)
            scale = CGSize(width: x, height: x > 0 ? (t.a * t.d - t.b * t.c) / x : hypot(t.c, t.d))
            rotation = atan2(t.b, t.a); move = CGSize(width: t.tx, height: t.ty)
        }
        var transform: CGAffineTransform {
            CGAffineTransform(a: scale.width * cos(rotation), b: scale.width * sin(rotation), c: -scale.height * sin(rotation), d: scale.height * cos(rotation), tx: move.width, ty: move.height)
        }
    }
}

extension CAAnimation {
    /// How long it is active, in its own time.
    func motuLength(or length: CFTimeInterval) -> CFTimeInterval {
        if repeatDuration > 0 { return repeatDuration }
        let once = (duration > 0 ? duration : length) * (autoreverses ? 2 : 1)
        return repeatCount > 0 ? (repeatCount.isFinite && repeatCount < 1e9 ? once * Double(repeatCount) : .infinity) : once
    }

    /// Gives each value it has at its parent's time, where it is active or held.
    fileprivate func motuApply(at time: CFTimeInterval, begun: CFTimeInterval, length: CFTimeInterval, _ set: (String, Any) -> Void) {
        let once = duration > 0 ? duration : length, whole = motuLength(or: length)
        guard once > 0 else { return }
        var local = (time - begun) * Double(speed) + timeOffset
        if time < begun {
            guard fillMode == .backwards || fillMode == .both else { return }
            local = timeOffset
        }
        if local > whole + 1e-6 {
            guard fillMode == .forwards || fillMode == .both || !isRemovedOnCompletion && fillMode == .forwards else { return }
        } else if local < -1e-6 {
            guard fillMode == .backwards || fillMode == .both else { return }
        }
        local = min(max(0, local), whole)
        var turn = (local / once).rounded(.down), at = local - turn * once
        if at < 1e-9, turn > 0, local >= whole { turn -= 1; at = once }
        if autoreverses, Int(turn) % 2 == 1 { at = once - at }
        let share = timingFunction.map { CGFloat($0.motuValue(at / once)) } ?? CGFloat(at / once)
        if let group = self as? CAAnimationGroup {
            for child in group.animations ?? [] { child.motuApply(at: Double(share) * once, begun: child.beginTime, length: once, set) }
        } else if let frames = self as? CAKeyframeAnimation, let path = frames.keyPath {
            if let value = frames.motuValue(share) { set(path, value) }
        } else if let basic = self as? CABasicAnimation, let path = basic.keyPath {
            let eased = basic is CASpringAnimation ? 1 - pow(1 - share, 3) : share
            if let from = basic.fromValue, let to = basic.toValue { if let value = Mixed.mix(from, to, eased) { set(path, value) } }
            else if let one = basic.toValue ?? basic.fromValue { set(path, one) }
        }
    }
}

extension CAKeyframeAnimation {
    fileprivate func motuValue(_ share: CGFloat) -> Any? {
        let places = path.map(CGPath.motuSteps), count = places?.count ?? values?.count ?? 0
        guard count > 0 else { return nil }
        let isDiscrete = calculationMode == .discrete
        var times = (keyTimes ?? []).map { CGFloat($0.doubleValue) }
        if times.count < count { let steps = isDiscrete ? count : max(1, count - 1); times = (0 ..< count).map { CGFloat($0) / CGFloat(steps) } }
        let i = (times.prefix(count).lastIndex { $0 <= share }) ?? 0
        func value(_ i: Int) -> Any { places.map { $0[i].end } ?? values![i] }
        guard !isDiscrete, i + 1 < count, times[i + 1] > times[i] else { return value(i) }
        var part = min(max(0, (share - times[i]) / (times[i + 1] - times[i])), 1)
        if let functions = timingFunctions, i < functions.count { part = CGFloat(functions[i].motuValue(Double(part))) }
        if let places { return places[i + 1].place(part) }
        return Mixed.mix(value(i), value(i + 1), part)
    }
}

extension CGPath {
    /// The points of a path which is followed, each with the way there from the one before.
    fileprivate static func motuSteps(_ path: CGPath) -> [(end: CGPoint, place: (CGFloat) -> CGPoint)] {
        var all: [(end: CGPoint, place: (CGFloat) -> CGPoint)] = [], at = CGPoint.zero, first = CGPoint.zero
        func step(_ e: CGPoint, _ place: @escaping (CGFloat) -> CGPoint) { all.append((e, place)); at = e }
        for element in path.elements {
            let s = at
            switch element {
            case let .moveToPoint(p): first = p; step(p) { _ in p }
            case let .addLineToPoint(p): step(p) { t in CGPoint(x: s.x + (p.x - s.x) * t, y: s.y + (p.y - s.y) * t) }
            case let .addQuadCurveToPoint(c, e): step(e) { t in let u = 1 - t; return CGPoint(x: u * u * s.x + 2 * u * t * c.x + t * t * e.x, y: u * u * s.y + 2 * u * t * c.y + t * t * e.y) }
            case let .addCurveToPoint(c, k, e):
                step(e) { t in
                    let u = 1 - t, (a, b, d, f) = (u * u * u, 3 * u * u * t, 3 * u * t * t, t * t * t)
                    return CGPoint(x: a * s.x + b * c.x + d * k.x + f * e.x, y: a * s.y + b * c.y + d * k.y + f * e.y)
                }
            case .closeSubpath: let p = first; step(p) { t in CGPoint(x: s.x + (p.x - s.x) * t, y: s.y + (p.y - s.y) * t) }
            }
        }
        return all
    }
}

/// A value between two others.
private enum Mixed {
    static func number(_ value: Any) -> CGFloat? {
        switch value {
        case let n as CGFloat: n
        case let n as Double: CGFloat(n)
        case let n as Float: CGFloat(n)
        case let n as Int: CGFloat(n)
        case let n as NSNumber: CGFloat(n.doubleValue)
        default: nil
        }
    }

    static func mix(_ a: Any, _ b: Any, _ t: CGFloat) -> Any? {
        func on(_ x: CGFloat, _ y: CGFloat) -> CGFloat { x + (y - x) * t }
        if let x = number(a), let y = number(b) { return on(x, y) }
        switch (a, b) {
        case let (x as CGPoint, y as CGPoint): return CGPoint(x: on(x.x, y.x), y: on(x.y, y.y))
        case let (x as CGSize, y as CGSize): return CGSize(width: on(x.width, y.width), height: on(x.height, y.height))
        case let (x as CGRect, y as CGRect): return CGRect(x: on(x.minX, y.minX), y: on(x.minY, y.minY), width: on(x.width, y.width), height: on(x.height, y.height))
        case let (x as CATransform3D, y as CATransform3D):
            let m = zip(x.motuRows, y.motuRows).map { zip($0, $1).map(on) }
            return CATransform3D(m11: m[0][0], m12: m[0][1], m13: m[0][2], m14: m[0][3], m21: m[1][0], m22: m[1][1], m23: m[1][2], m24: m[1][3],
                                 m31: m[2][0], m32: m[2][1], m33: m[2][2], m34: m[2][3], m41: m[3][0], m42: m[3][1], m43: m[3][2], m44: m[3][3])
        case let (x as [Any], y as [Any]):
            let all = zip(x, y).compactMap { mix($0, $1, t) }
            return all.count == min(x.count, y.count) && x.count == y.count ? (all.allSatisfy { $0 is CGFloat } ? all.map { NSNumber(value: Double($0 as! CGFloat)) } : all) : t < 0.5 ? a : b
        default: break
        }
        if let x = (a as AnyObject) as? CGColor, let y = (b as AnyObject) as? CGColor {
            guard let p = rgba(x), let q = rgba(y) else { return t < 0.5 ? a : b }
            return CGColor(srgbRed: on(p[0], q[0]), green: on(p[1], q[1]), blue: on(p[2], q[2]), alpha: on(p[3], q[3]))
        }
        if let x = (a as AnyObject) as? CGPath, let y = (b as AnyObject) as? CGPath {
            let all = CGPath(), one = x.elements, other = y.elements
            guard one.count == other.count else { return t < 0.5 ? a : b }
            func at(_ p: CGPoint, _ q: CGPoint) -> CGPoint { CGPoint(x: on(p.x, q.x), y: on(p.y, q.y)) }
            for pair in zip(one, other) {
                switch pair {
                case let (.moveToPoint(p), .moveToPoint(q)): all.move(to: at(p, q))
                case let (.addLineToPoint(p), .addLineToPoint(q)): all.addLine(to: at(p, q))
                case let (.addQuadCurveToPoint(c, p), .addQuadCurveToPoint(d, q)): all.addQuadCurve(to: at(p, q), control: at(c, d))
                case let (.addCurveToPoint(c, e, p), .addCurveToPoint(d, f, q)): all.addCurve(to: at(p, q), control1: at(c, d), control2: at(e, f))
                case (.closeSubpath, .closeSubpath): all.closeSubpath()
                default: return t < 0.5 ? a : b
                }
            }
            return all
        }
        return t < 0.5 ? a : b
    }

    private static func rgba(_ color: CGColor) -> [CGFloat]? {
        guard let c = color.components else { return nil }
        return c.count == 4 ? c : c.count == 2 ? [c[0], c[0], c[0], c[1]] : nil
    }
}

extension CAMediaTimingFunction {
    /// Its two control points, as Apple's documentation of each name gives them.
    var motuPoints: [Double] {
        if let points = _stubValues.stored("CAMediaTimingFunction.points") as? [Double] { return points }
        switch (_stubValues.stored("CAMediaTimingFunction.name") as? CAMediaTimingFunctionName)?.rawValue {
        case "easeIn": return [0.42, 0, 1, 1]
        case "easeOut": return [0, 0, 0.58, 1]
        case "easeInEaseOut": return [0.42, 0, 0.58, 1]
        case "default": return [0.25, 0.1, 0.25, 1]
        default: return [0, 0, 1, 1]
        }
    }

    func motuValue(_ x: Double) -> Double {
        let p = motuPoints
        if p[0] == p[1], p[2] == p[3] { return x }
        func on(_ a: Double, _ b: Double, _ t: Double) -> Double { let u = 1 - t; return 3 * u * u * t * a + 3 * u * t * t * b + t * t * t }
        var low = 0.0, high = 1.0
        for _ in 0 ..< 30 { let t = (low + high) / 2; if on(p[0], p[2], t) < x { low = t } else { high = t } }
        return on(p[1], p[3], (low + high) / 2)
    }
}
