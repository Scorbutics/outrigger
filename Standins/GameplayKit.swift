// GameplayKit's sources of chance, by its public documentation: whole numbers in a range, evenly spread or bell shaped, and
// shuffles. A source with a seed gives the same numbers every time, but not the numbers iOS gives for that seed. No other part of
// the framework (state machines, path finding, strategists) is here.
import Foundation

public protocol GKRandom {
    func nextInt() -> Int
    func nextInt(upperBound: Int) -> Int
    func nextUniform() -> Float
    func nextBool() -> Bool
}

open class GKRandomSource: NSObject, GKRandom, @unchecked Sendable {
    var state = UInt64.random(in: .min ... .max)
    public override init() { super.init() }
    open class func sharedRandom() -> GKRandomSource { shared }
    static let shared = GKRandomSource()
    func draw() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state; z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9; z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
    open func nextInt() -> Int { Int(Int32(truncatingIfNeeded: draw())) }
    open func nextInt(upperBound: Int) -> Int { upperBound > 0 ? Int(draw() % UInt64(upperBound)) : 0 }
    open func nextUniform() -> Float { Float(draw() >> 40) / Float(1 << 24) }
    open func nextBool() -> Bool { draw() & 1 == 1 }
    open func arrayByShufflingObjects(in array: [Any]) -> [Any] {
        var a = array; for i in a.indices.reversed() where i > 0 { a.swapAt(i, nextInt(upperBound: i + 1)) }; return a
    }
}
open class GKARC4RandomSource: GKRandomSource, @unchecked Sendable {
    open var seed: Data { didSet { start() } }
    public override init() { seed = withUnsafeBytes(of: UInt64.random(in: .min ... .max)) { Data($0) }; super.init(); start() }
    public init(seed: Data) { self.seed = seed; super.init(); start() }
    func start() { state = seed.reduce(14_695_981_039_346_656_037) { ($0 ^ UInt64($1)) &* 1_099_511_628_211 } }
    open func dropValues(_ count: Int) { for _ in 0..<max(0, count) { _ = draw() } }
}
open class GKLinearCongruentialRandomSource: GKRandomSource, @unchecked Sendable {
    open var seed: UInt64 { didSet { state = seed } }
    public override init() { seed = .random(in: .min ... .max); super.init(); state = seed }
    public init(seed: UInt64) { self.seed = seed; super.init(); state = seed }
}
open class GKMersenneTwisterRandomSource: GKRandomSource, @unchecked Sendable {
    open var seed: UInt64 { didSet { state = seed } }
    public override init() { seed = .random(in: .min ... .max); super.init(); state = seed }
    public init(seed: UInt64) { self.seed = seed; super.init(); state = seed }
}

open class GKRandomDistribution: NSObject, GKRandom, @unchecked Sendable {
    let source: any GKRandom
    public let lowestValue: Int, highestValue: Int
    open var numberOfPossibleOutcomes: Int { highestValue - lowestValue + 1 }
    public required init(randomSource source: any GKRandom, lowestValue lowest: Int, highestValue highest: Int) { self.source = source; lowestValue = lowest; highestValue = max(lowest, highest) }
    public convenience init(lowestValue lowest: Int, highestValue highest: Int) { self.init(randomSource: GKRandomSource.sharedRandom(), lowestValue: lowest, highestValue: highest) }
    public convenience init(forDieWithSideCount sides: Int) { self.init(lowestValue: 1, highestValue: sides) }
    open class func d6() -> Self { Self(randomSource: GKRandomSource.sharedRandom(), lowestValue: 1, highestValue: 6) }
    open class func d20() -> Self { Self(randomSource: GKRandomSource.sharedRandom(), lowestValue: 1, highestValue: 20) }
    open func nextInt() -> Int { lowestValue + source.nextInt(upperBound: numberOfPossibleOutcomes) }
    open func nextInt(upperBound: Int) -> Int { min(nextInt(), upperBound - 1) }
    open func nextUniform() -> Float { Float(nextInt() - lowestValue) / Float(max(1, highestValue - lowestValue)) }
    open func nextBool() -> Bool { nextUniform() >= 0.5 }
}
open class GKGaussianDistribution: GKRandomDistribution, @unchecked Sendable {
    /// Three deviations to either side of the middle, as documented.
    public private(set) lazy var mean = Float(lowestValue + highestValue) / 2
    public private(set) lazy var deviation = Float(highestValue - lowestValue) / 6
    public convenience init(randomSource source: any GKRandom, mean: Float, deviation: Float) {
        self.init(randomSource: source, lowestValue: Int((mean - 3 * deviation).rounded()), highestValue: Int((mean + 3 * deviation).rounded())); self.mean = mean; self.deviation = deviation
    }
    open override func nextInt() -> Int {
        while true {
            let u = max(source.nextUniform(), .leastNormalMagnitude), v = source.nextUniform()
            let n = Int((mean + deviation * (-2 * log(u)).squareRoot() * cos(2 * .pi * v)).rounded())
            if n >= lowestValue, n <= highestValue { return n }
        }
    }
}
/// Every value once before any comes again.
open class GKShuffledDistribution: GKRandomDistribution, @unchecked Sendable {
    var bag: [Int] = []
    open override func nextInt() -> Int {
        if bag.isEmpty { bag = Array(lowestValue...highestValue) }
        return bag.remove(at: source.nextInt(upperBound: bag.count))
    }
}
