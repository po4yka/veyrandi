import Foundation
import Testing
@testable import VeyrandiUI

@Suite("Lumen hero kit (docs/design/lumen-elements-integration.md)")
struct LumenHeroKitTests {
    @Test("The band limit has one value")
    func bandLimit() {
        #expect(LumenHeroBand.limit == 0.25)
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

    @Test("The band grows with the tilt and is gone at the neutral position")
    func bandPresence() {
        #expect(LumenHeroBand.presence(tilt: 0) == 0)
        #expect(LumenHeroBand.presence(tilt: 0.003) < LumenHeroBand.least)
        #expect(abs(LumenHeroBand.presence(tilt: -0.15) - 0.5) < 1e-12)
        #expect(LumenHeroBand.presence(tilt: 0.3) == 1)
        #expect(LumenHeroBand.presence(tilt: -1) == 1)
        let tilts = stride(from: 0.0, through: 1.0, by: 0.05).map { LumenHeroBand.presence(tilt: $0) }
        #expect(zip(tilts, tilts.dropFirst()).allSatisfy { $0 <= $1 })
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

    @Test("The loop time keeps its speed until the change and does not jump at it")
    func pace() {
        var pace = LumenHeroPace(speed: 1)
        #expect(pace.time(at: 4) == 4)
        pace.change(to: 2, at: 4)
        #expect(pace.time(at: 4) == 4)
        #expect(pace.time(at: 6) == 8)
        pace.change(to: 0.5, at: 6)
        #expect(pace.time(at: 6) == 8)
        #expect(pace.time(at: 10) == 10)
        #expect(pace.speed == 0.5)
    }

    @Test("A cover stops the loop time, and the time does not jump when the cover goes away")
    func cover() {
        func runs(covered: Bool) -> Bool {
            LumenLoop.Conditions(
                onScreen: true, sceneActive: true, covered: covered, reduceMotion: false, lowPower: false,
                hot: false
            ).runs
        }
        let start = Date(timeIntervalSinceReferenceDate: 1000)
        var loop = LumenLoop()
        loop.set(running: runs(covered: false), at: start)
        #expect(loop.time(at: start + 4) == 4)
        loop.set(running: runs(covered: true), at: start + 4)
        #expect(!loop.isRunning)
        #expect(loop.time(at: start + 60) == 4)
        loop.set(running: runs(covered: false), at: start + 60)
        #expect(loop.time(at: start + 60) == 4)
        #expect(loop.time(at: start + 62) == 6)
    }
}
