import Testing
@testable import Translator

@Suite("Double copy detector")
struct DoubleCopyDetectorTests {
    @Test("a single press does not trigger")
    func singlePress() {
        var sut = DoubleCopyDetector()

        let result1 = sut.registerPress(at: 10)
        #expect(result1 == false)
    }

    @Test("two quick presses trigger on the second")
    func twoQuickPresses() {
        var sut = DoubleCopyDetector()
        _ = sut.registerPress(at: 10)

        let result1 = sut.registerPress(at: 10.3)
        #expect(result1)
    }

    @Test("two slow presses do not trigger")
    func twoSlowPresses() {
        var sut = DoubleCopyDetector()
        _ = sut.registerPress(at: 10)

        let result1 = sut.registerPress(at: 11)
        #expect(result1 == false)
    }

    @Test("the gap limit itself still counts")
    func boundary() {
        var sut = DoubleCopyDetector(interval: 0.5)
        _ = sut.registerPress(at: 10)

        let result1 = sut.registerPress(at: 10.5)
        #expect(result1)
    }

    @Test("a third quick press starts a new pair instead of triggering again")
    func thirdPress() {
        var sut = DoubleCopyDetector()
        _ = sut.registerPress(at: 10)
        let result1 = sut.registerPress(at: 10.2)
        #expect(result1)

        let result2 = sut.registerPress(at: 10.4)
        #expect(result2 == false)
        let result3 = sut.registerPress(at: 10.6)
        #expect(result3)
    }

    @Test("a slow press becomes the first of a new pair")
    func slowPressStartsNewPair() {
        var sut = DoubleCopyDetector()
        _ = sut.registerPress(at: 10)
        _ = sut.registerPress(at: 12)

        let result1 = sut.registerPress(at: 12.2)
        #expect(result1)
    }

    @Test("a clock that goes backwards never triggers")
    func clockGoesBackwards() {
        var sut = DoubleCopyDetector()
        _ = sut.registerPress(at: 10)

        let result1 = sut.registerPress(at: 9.9)
        #expect(result1 == false)
    }

    @Test("reset forgets the previous press")
    func reset() {
        var sut = DoubleCopyDetector()
        _ = sut.registerPress(at: 10)
        sut.reset()

        let result1 = sut.registerPress(at: 10.2)
        #expect(result1 == false)
    }
}
