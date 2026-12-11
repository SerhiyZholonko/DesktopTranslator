import CoreGraphics
import Factory
import Foundation
import Testing
@testable import Translator

extension ContainerDependentTests {
    @MainActor
    @Suite("Hover translation coordinator", .serialized)
    struct HoverTranslationCoordinatorTests {

        // MARK: - Setup
        let monitor = MockOptionHoldMonitorService()
        let reader = MockScreenTextReader()
        let translation = MockTranslationService()
        let panel = MockHoverPanelPresenter()

        /// Lets a test move the cursor and set the target language after the coordinator is built.
        @MainActor
        final class Environment {
            var mouse = CGPoint(x: 100, y: 700)
            var target: TranslationLanguage? = .fixture("uk")
            var source: TranslationLanguage?
        }
        let environment = Environment()

        init() {
            Container.shared.reset()
            let monitor = monitor, reader = reader, translation = translation, panel = panel
            Container.shared.optionHoldMonitorService.register { monitor }
            Container.shared.screenTextReader.register { reader }
            Container.shared.translationService.register { translation }
            Container.shared.hoverPanelPresenter.register { panel }
        }

        private func makeSUT(holdDelay: Duration = .zero) -> HoverTranslationCoordinator {
            let environment = environment
            return HoverTranslationCoordinator(
                holdDelay: holdDelay,
                targetLanguage: { environment.target },
                sourceLanguage: { environment.source },
                mouseLocation: { environment.mouse },
                primaryScreenHeight: { 900 }
            )
        }

        // MARK: - Translating

        @Test("reads the paragraph under the cursor and shows its translation")
        func translatesParagraph() async {
            reader.paragraphToReturn = "Hello"
            let sut = makeSUT()

            await sut.translateUnderCursor()

            #expect(panel.shown.map(\.content) == [.loading, .translation("translated: Hello")])
            #expect(panel.shown.allSatisfy { $0.mouse == CGPoint(x: 100, y: 700) })
        }

        @Test("converts the AppKit cursor position to top-left screen coordinates")
        func convertsCoordinates() async {
            reader.paragraphToReturn = "Hello"
            let sut = makeSUT()

            await sut.translateUnderCursor()

            #expect(reader.requestedPoints == [CGPoint(x: 100, y: 200)])
        }

        @Test("no text under the cursor shows nothing")
        func noTextShowsNothing() async {
            reader.paragraphToReturn = nil
            let sut = makeSUT()

            await sut.translateUnderCursor()

            #expect(panel.shown.isEmpty)
            #expect(translation.translateCallCount == 0)
        }

        @Test("a missing permission is shown as a message")
        func permissionErrorShown() async {
            reader.errorToThrow = .screenRecordingDenied
            let sut = makeSUT()

            await sut.translateUnderCursor()

            #expect(panel.lastContent == .message(AppError.screenRecordingDenied.errorDescription ?? ""))
        }

        @Test("a translation failure is shown as a message")
        func translationErrorShown() async {
            reader.paragraphToReturn = "Hello"
            translation.errorToThrow = AppError.sameLanguage
            let sut = makeSUT()

            await sut.translateUnderCursor()

            #expect(panel.lastContent == .message(AppError.sameLanguage.errorDescription ?? ""))
        }

        @Test("without a target language nothing is read or shown")
        func noTargetLanguage() async {
            environment.target = nil
            reader.paragraphToReturn = "Hello"
            let sut = makeSUT()

            await sut.translateUnderCursor()

            #expect(panel.shown.isEmpty)
            #expect(reader.requestedPoints.isEmpty)
        }

        // MARK: - Source language

        @Test("with automatic source detection English is assumed")
        func defaultsToEnglish() async {
            reader.paragraphToReturn = "Describe"
            let sut = makeSUT()

            await sut.translateUnderCursor(scope: .word)

            #expect(translation.lastSource?.id == "en")
            #expect(translation.lastTarget?.id == "uk")
        }

        @Test("a source language chosen in the main translator wins")
        func usesSelectedSource() async {
            environment.source = .fixture("de")
            reader.paragraphToReturn = "Hallo"
            let sut = makeSUT()

            await sut.translateUnderCursor()

            #expect(translation.lastSource?.id == "de")
        }

        @Test("with English as the target the language is detected instead")
        func englishTargetDetects() async {
            environment.target = .fixture("en")
            reader.paragraphToReturn = "Привіт"
            let sut = makeSUT()

            await sut.translateUnderCursor()

            #expect(translation.lastSource == nil)
        }

        // MARK: - Gesture

        @Test("holding Option translates after the delay")
        func holdTranslates() async {
            reader.paragraphToReturn = "Hello"
            let sut = makeSUT()

            sut.handle(.started)
            await sut.activeTask?.value

            #expect(panel.lastContent == .translation("translated: Hello"))
        }

        @Test("releasing before the delay translates nothing")
        func releaseBeforeDelay() async {
            reader.paragraphToReturn = "Hello"
            let sut = makeSUT(holdDelay: .seconds(10))

            sut.handle(.started)
            let task = sut.activeTask
            sut.handle(.ended)
            await task?.value

            #expect(panel.shown.isEmpty)
            #expect(reader.requestedPoints.isEmpty)
            #expect(sut.activeTask == nil)
        }

        @Test("releasing Option hides the panel", arguments: [OptionHoldChange.ended, .interrupted])
        func releaseHides(_ change: OptionHoldChange) async {
            reader.paragraphToReturn = "Hello"
            let sut = makeSUT()
            sut.handle(.started)
            await sut.activeTask?.value

            sut.handle(change)

            #expect(panel.isVisible == false)
        }

        @Test("a double tap translates a word at once, without the hold delay")
        func doubleTapTranslatesWord() async {
            reader.paragraphToReturn = "Hello"
            let sut = makeSUT(holdDelay: .seconds(10))

            sut.handle(.startedWord)
            await sut.activeTask?.value

            #expect(reader.requestedScopes == [.word])
            #expect(panel.lastContent == .translation("translated: Hello"))
        }

        @Test("a hold reads a paragraph")
        func holdReadsParagraph() async {
            reader.paragraphToReturn = "Hello"
            let sut = makeSUT()

            sut.handle(.started)
            await sut.activeTask?.value

            #expect(reader.requestedScopes == [.paragraph])
        }

        @Test("releasing after a double tap hides the panel")
        func doubleTapReleaseHides() async {
            reader.paragraphToReturn = "Hello"
            let sut = makeSUT()
            sut.handle(.startedWord)
            await sut.activeTask?.value

            sut.handle(.ended)

            #expect(panel.isVisible == false)
        }

        // MARK: - Cursor movement

        @Test("moving the cursor far away hides the panel")
        func farMoveHides() async {
            reader.paragraphToReturn = "Hello"
            let sut = makeSUT()
            await sut.translateUnderCursor()

            environment.mouse = CGPoint(x: 300, y: 700)
            sut.handle(.cursorMoved)

            #expect(panel.isVisible == false)
        }

        @Test("a small cursor drift keeps the panel")
        func smallMoveKeeps() async {
            reader.paragraphToReturn = "Hello"
            let sut = makeSUT()
            await sut.translateUnderCursor()

            environment.mouse = CGPoint(x: 120, y: 710)
            sut.handle(.cursorMoved)

            #expect(panel.isVisible)
        }

        @Test("moving the cursor with no panel does nothing")
        func moveWithoutPanel() {
            let sut = makeSUT()

            sut.handle(.cursorMoved)

            #expect(panel.hideCount == 0)
        }

        // MARK: - Lifecycle

        @Test("enabling starts the monitor; disabling stops it and hides the panel")
        func startsAndStops() {
            let sut = makeSUT()

            sut.update(isEnabled: true)
            #expect(monitor.isRunning)

            sut.update(isEnabled: false)
            #expect(monitor.isRunning == false)
            #expect(panel.hideCount == 1)
        }

        @Test("events from the monitor reach the coordinator")
        func monitorEventsHandled() async {
            reader.paragraphToReturn = "Hello"
            let sut = makeSUT()
            sut.update(isEnabled: true)

            monitor.send(.started)
            await sut.activeTask?.value

            #expect(panel.lastContent == .translation("translated: Hello"))
        }
    }
}
