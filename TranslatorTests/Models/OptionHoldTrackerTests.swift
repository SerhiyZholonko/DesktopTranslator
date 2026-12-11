import Testing
@testable import Translator

@Suite("Option hold tracker")
struct OptionHoldTrackerTests {
    @Test("Option alone starts a hold")
    func optionStarts() {
        var sut = OptionHoldTracker()

        #expect(sut.modifiersChanged(optionDown: true, otherModifiersDown: false) == .started)
        #expect(sut.isHolding)
    }

    @Test("releasing Option ends the hold")
    func releaseEnds() {
        var sut = OptionHoldTracker()
        _ = sut.modifiersChanged(optionDown: true, otherModifiersDown: false)

        #expect(sut.modifiersChanged(optionDown: false, otherModifiersDown: false) == .ended)
        #expect(sut.isHolding == false)
    }

    @Test("Option together with another modifier does not start a hold")
    func optionWithShift() {
        var sut = OptionHoldTracker()

        #expect(sut.modifiersChanged(optionDown: true, otherModifiersDown: true) == nil)
        #expect(sut.isHolding == false)
    }

    @Test("adding another modifier during a hold interrupts it")
    func modifierInterrupts() {
        var sut = OptionHoldTracker()
        _ = sut.modifiersChanged(optionDown: true, otherModifiersDown: false)

        #expect(sut.modifiersChanged(optionDown: true, otherModifiersDown: true) == .interrupted)
        #expect(sut.isHolding == false)
    }

    @Test("a key or click during a hold interrupts it")
    func inputInterrupts() {
        var sut = OptionHoldTracker()
        _ = sut.modifiersChanged(optionDown: true, otherModifiersDown: false)

        #expect(sut.otherInputOccurred() == .interrupted)
        #expect(sut.isHolding == false)
    }

    @Test("a key press without a hold changes nothing")
    func inputWithoutHold() {
        var sut = OptionHoldTracker()

        #expect(sut.otherInputOccurred() == nil)
    }

    @Test("after an interruption the hold does not restart until everything is released")
    func disarmedUntilReleased() {
        var sut = OptionHoldTracker()
        _ = sut.modifiersChanged(optionDown: true, otherModifiersDown: false)
        _ = sut.otherInputOccurred()

        // Option is still down and Shift comes and goes: that must not start a new hold.
        #expect(sut.modifiersChanged(optionDown: true, otherModifiersDown: true) == nil)
        #expect(sut.modifiersChanged(optionDown: true, otherModifiersDown: false) == nil)

        _ = sut.modifiersChanged(optionDown: false, otherModifiersDown: false)
        #expect(sut.modifiersChanged(optionDown: true, otherModifiersDown: false) == .started)
    }

    @Test("repeated flag events while holding change nothing")
    func repeatedFlags() {
        var sut = OptionHoldTracker()
        _ = sut.modifiersChanged(optionDown: true, otherModifiersDown: false)

        #expect(sut.modifiersChanged(optionDown: true, otherModifiersDown: false) == nil)
    }

    @Test("releasing another modifier alone does nothing")
    func releasingShiftAlone() {
        var sut = OptionHoldTracker()
        _ = sut.modifiersChanged(optionDown: false, otherModifiersDown: true)

        #expect(sut.modifiersChanged(optionDown: false, otherModifiersDown: false) == nil)
    }
}
