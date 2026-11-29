import Foundation
import Testing
@testable import VeyrandiUI

@Suite("Lumen hero kit (docs/design/lumen-elements-integration.md)")
struct LumenHeroKitTests {
    static let start = Date(timeIntervalSinceReferenceDate: 1000)

    @Test("The band limit has one value")
    func bandLimit() {
        #expect(LumenHeroBand.limit == 0.3)
    }

    @Test("The composited band gives the strength of the band math", arguments: [false, true])
    func bandProfile(dark: Bool) {
        let profile = LumenHeroBand.profile(peak: dark ? 1 : LumenHeroBand.limit)
        let span = LumenHeroBand.width * LumenHeroBand.spread * 2
        for tilt in [-1.0, -0.3, 0, 0.6, 1] {
            for stop in profile {
                let place = LumenHeroBand.center(tilt: tilt) + (stop.place - 0.5) * span
                let gain = LumenHeroBand.gain(at: place, tilt: tilt)
                for base in [0.22, 0.5, 0.7, 1] {
                    let drawn = dark ? min(base + base * LumenHeroBand.limit * stop.cover, 1) : base * (1 - stop.cover)
                    #expect(abs(drawn - LumenHeroBand.strength(base, gain: gain, dark: dark)) < 1e-9)
                }
            }
        }
    }

    @Test("The band profile ends below one step of an 8 bit channel")
    func bandProfileEnds() throws {
        let profile = LumenHeroBand.profile(peak: 1)
        #expect(profile.count == LumenHeroBand.steps + 1)
        #expect(try #require(profile.first).cover < 1.0 / 255)
        #expect(try #require(profile.last).cover < 1.0 / 255)
        #expect(profile[LumenHeroBand.steps / 2].cover == 1)
    }

    @Test("A split with no least count keeps the largest remainder result")
    func splitPlain() {
        #expect(LumenHeroThreads.split([0.5, 0.3, 0.2], into: 10) == [5, 3, 2])
        #expect(LumenHeroThreads.split([0.546, 0.2, 0.12, 0.08, 0.054], into: 10) == [5, 2, 1, 1, 1])
        #expect(LumenHeroThreads.split([0.6, 0.4], into: 1) == [1, 0])
        #expect(LumenHeroThreads.split([0, 0], into: 3) == [0, 0])
        #expect(LumenHeroThreads.split([.nan, 0.5], into: 10) == [0, 10])
        #expect(LumenHeroThreads.split([.infinity, 0.5], into: 10) == [0, 0])
        #expect(LumenHeroThreads.split([], into: 5).isEmpty)
    }

    @Test("A least count gives each part with an amount its threads and keeps the total")
    func splitLeast() {
        #expect(LumenHeroThreads.split([0.97, 0.02, 0.01], into: 24) == [23, 1, 0])
        #expect(LumenHeroThreads.split([0.97, 0.02, 0.01], into: 24, least: 1) == [22, 1, 1])
        #expect(LumenHeroThreads.split([0.97, 0.02, 0.01], into: 24, least: 2) == [20, 2, 2])
        #expect(LumenHeroThreads.split([0.97, 0, 0.03], into: 24, least: 2) == [22, 0, 2])
        for least in 0...3 {
            let counts = LumenHeroThreads.split([0.5, 0.25, 0.15, 0.07, 0.03], into: 24, least: least)
            #expect(counts.reduce(0, +) == 24)
            #expect(counts.allSatisfy { $0 >= least })
        }
    }

    @Test("A least count that the threads cannot give stops with the total kept")
    func splitLeastShort() {
        let counts = LumenHeroThreads.split([0.4, 0.3, 0.2, 0.1], into: 3, least: 1)
        #expect(counts.reduce(0, +) == 3)
        #expect(counts.allSatisfy { $0 <= 1 })
    }

    @Test("The lit threads are the part of the larger total that is the difference")
    func litThreads() {
        #expect(LumenHeroThreads.lit(income: 3410, spending: 1378.22) == 14)
        #expect(LumenHeroThreads.lit(income: 2900, spending: 3312.80) == 3)
        #expect(LumenHeroThreads.lit(income: 1000, spending: 0) == 24)
        #expect(LumenHeroThreads.lit(income: 500, spending: 500) == 0)
        #expect(LumenHeroThreads.speed(pace: 0) == 0.55)
        #expect(abs(LumenHeroThreads.speed(pace: 5) - 1.9) < 1e-9)
    }

    @Test("The running light stays in one turn and its head passes the two ends of a track")
    func runningLight() {
        for index in 0..<LumenHeroThreads.count {
            let seed = LumenHeroThreads.seed(index)
            #expect(seed >= 0 && seed < 1)
            for time in stride(from: 0.0, through: 400, by: 7.3) {
                let turn = LumenHeroThreads.turn(seed: seed, time: time)
                #expect(turn >= 0 && turn < 1)
            }
        }
        #expect(LumenHeroThreads.head(turn: 0) < 0)
        #expect(LumenHeroThreads.head(turn: 1) > 1.22)
        #expect(LumenHeroThreads.ease(-1) == 0)
        #expect(LumenHeroThreads.ease(0.5) == 0.5)
        #expect(LumenHeroThreads.ease(2) == 1)
    }

    @Test("A loop runs only on screen in an active scene with no stop condition")
    func loopRule() {
        for mask in 0..<32 {
            let flags = (0..<5).map { mask & (1 << $0) != 0 }
            let runs = LumenHeroFlow.runs(
                onScreen: flags[0], sceneActive: flags[1], reduceMotion: flags[2], lowPower: flags[3], hot: flags[4])
            #expect(runs == (flags[0] && flags[1] && !flags[2] && !flags[3] && !flags[4]))
        }
        #expect(!LumenHeroFlow.isHot(.nominal))
        #expect(!LumenHeroFlow.isHot(.fair))
        #expect(LumenHeroFlow.isHot(.serious))
        #expect(LumenHeroFlow.isHot(.critical))
    }

    @Test("The loop time stops in a pause and does not jump at a speed change")
    func flowTime() {
        var flow = LumenHeroFlow()
        #expect(flow.time(at: Self.start.addingTimeInterval(50), speed: 1) == 0)
        flow.set(running: true, speed: 1, at: Self.start)
        #expect(flow.time(at: Self.start.addingTimeInterval(4), speed: 1) == 4)
        flow.change(speed: 1, at: Self.start.addingTimeInterval(4))
        #expect(flow.time(at: Self.start.addingTimeInterval(4), speed: 2) == 4)
        #expect(flow.time(at: Self.start.addingTimeInterval(6), speed: 2) == 8)
        flow.set(running: false, speed: 2, at: Self.start.addingTimeInterval(6))
        #expect(!flow.isRunning)
        #expect(flow.time(at: Self.start.addingTimeInterval(60), speed: 2) == 8)
        flow.change(speed: 2, at: Self.start.addingTimeInterval(60))
        flow.set(running: true, speed: 0.5, at: Self.start.addingTimeInterval(100))
        #expect(flow.time(at: Self.start.addingTimeInterval(104), speed: 0.5) == 10)
        #expect(flow.time(at: Self.start.addingTimeInterval(90), speed: 0.5) == 8)
    }
}
