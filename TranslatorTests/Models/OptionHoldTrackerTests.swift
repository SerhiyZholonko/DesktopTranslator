import Testing
@testable import Translator

@Suite("Option hold tracker")
struct OptionHoldTrackerTests {
    private func press(_ sut: inout OptionHoldTracker, at time: Double) -> OptionHoldChange? {
        sut.modifiersChanged(optionDown: true, otherModifiersDown: false, at: time)
    }

    private func release(_ sut: inout OptionHoldTracker, at time: Double) -> OptionHoldChange? {
        sut.modifiersChanged(optionDown: false, otherModifiersDown: false, at: time)
    }

    // MARK: - Hold

    @Test("Option alone starts a hold")
    func optionStarts() {
        var sut = OptionHoldTracker()

        #expect(press(&sut, at: 1) == .started)
        #expect(sut.isHolding)
    }

    @Test("releasing Option ends the hold")
    func releaseEnds() {
        var sut = OptionHoldTracker()
        _ = press(&sut, at: 1)

        #expect(release(&sut, at: 2) == .ended)
        #expect(sut.isHolding == false)
    }

    @Test("Option together with another modifier does not start a hold")
    func optionWithShift() {
        var sut = OptionHoldTracker()

        #expect(sut.modifiersChanged(optionDown: true, otherModifiersDown: true, at: 1) == nil)
        #expect(sut.isHolding == false)
    }

    @Test("adding another modifier during a hold interrupts it")
    func modifierInterrupts() {
        var sut = OptionHoldTracker()
        _ = press(&sut, at: 1)

        #expect(sut.modifiersChanged(optionDown: true, otherModifiersDown: true, at: 1.1) == .interrupted)
        #expect(sut.isHolding == false)
    }

    @Test("a key or click during a hold interrupts it")
    func inputInterrupts() {
        var sut = OptionHoldTracker()
        _ = press(&sut, at: 1)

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
        _ = press(&sut, at: 1)
        _ = sut.otherInputOccurred()

        // Option is still down and Shift comes and goes: that must not start a new hold.
        #expect(sut.modifiersChanged(optionDown: true, otherModifiersDown: true, at: 1.2) == nil)
        #expect(sut.modifiersChanged(optionDown: true, otherModifiersDown: false, at: 1.3) == nil)

        _ = release(&sut, at: 1.4)
        #expect(press(&sut, at: 5) == .started)
    }

    @Test("repeated flag events while holding change nothing")
    func repeatedFlags() {
        var sut = OptionHoldTracker()
        _ = press(&sut, at: 1)

        #expect(press(&sut, at: 1.1) == nil)
    }

    @Test("releasing another modifier alone does nothing")
    func releasingShiftAlone() {
        var sut = OptionHoldTracker()
        _ = sut.modifiersChanged(optionDown: false, otherModifiersDown: true, at: 1)

        #expect(release(&sut, at: 1.1) == nil)
    }

    // MARK: - Double tap

    @Test("a quick second press right after a tap starts a word translation")
    func doubleTap() {
        var sut = OptionHoldTracker()
        _ = press(&sut, at: 1.0)
        _ = release(&sut, at: 1.1)

        #expect(press(&sut, at: 1.3) == .startedWord)
        #expect(release(&sut, at: 1.4) == .ended)
    }

    @Test("a second press after the double-tap window is a normal hold")
    func secondPressTooLate() {
        var sut = OptionHoldTracker()
        _ = press(&sut, at: 1.0)
        _ = release(&sut, at: 1.1)

        #expect(press(&sut, at: 1.6) == .started)
    }

    @Test("a long first press is a hold, not a tap")
    func longFirstPressIsNotTap() {
        var sut = OptionHoldTracker()
        _ = press(&sut, at: 1.0)
        _ = release(&sut, at: 2.0)

        #expect(press(&sut, at: 2.1) == .started)
    }

    @Test("the window is measured from the release of the tap")
    func windowFromRelease() {
        var sut = OptionHoldTracker()
        _ = press(&sut, at: 1.0)
        _ = release(&sut, at: 1.2)

        // 0.35 s after the release (but 0.55 s after the first press): still a double tap.
        #expect(press(&sut, at: 1.55) == .startedWord)
    }

    @Test("a key between the taps breaks the double tap")
    func keyBetweenTaps() {
        var sut = OptionHoldTracker()
        _ = press(&sut, at: 1.0)
        _ = release(&sut, at: 1.1)
        _ = sut.otherInputOccurred()

        #expect(press(&sut, at: 1.3) == .started)
    }

    @Test("the press of a double tap never starts another double tap")
    func tripleTap() {
        var sut = OptionHoldTracker()
        _ = press(&sut, at: 1.0)
        _ = release(&sut, at: 1.1)
        _ = press(&sut, at: 1.3)
        _ = release(&sut, at: 1.4)

        #expect(press(&sut, at: 1.5) == .started)
    }

    @Test("a double tap is not possible while another modifier is down")
    func doubleTapWithShift() {
        var sut = OptionHoldTracker()
        _ = press(&sut, at: 1.0)
        _ = release(&sut, at: 1.1)

        #expect(sut.modifiersChanged(optionDown: true, otherModifiersDown: true, at: 1.3) == nil)
    }
}
