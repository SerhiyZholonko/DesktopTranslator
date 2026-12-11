import Factory
import Foundation
import Testing
@testable import Translator

extension ContainerDependentTests {
    @MainActor
    @Suite("Double copy coordinator", .serialized)
    struct DoubleCopyCoordinatorTests {

        // MARK: - Setup
        let monitor: MockDoubleCopyMonitorService

        init() {
            Container.shared.reset()
            let mock = MockDoubleCopyMonitorService()
            Container.shared.doubleCopyMonitorService.register { mock }
            monitor = mock
        }

        /// Collects what the coordinator reports, so tests can inspect it.
        @MainActor
        final class Recorder {
            var texts: [String] = []
            var windowOpens = 0
        }

        private func makeSUT(clipboard: String?, recorder: Recorder) -> DoubleCopyCoordinator {
            let sut = DoubleCopyCoordinator(
                settleDelay: .zero,
                readClipboard: { clipboard },
                onText: { recorder.texts.append($0) }
            )
            sut.attach { recorder.windowOpens += 1 }
            return sut
        }

        // MARK: - Handling

        @Test("passes the copied text on and opens the window")
        func handlesCopiedText() async {
            let recorder = Recorder()
            let sut = makeSUT(clipboard: "Hello", recorder: recorder)

            await sut.handleDoubleCopy()

            #expect(recorder.texts == ["Hello"])
            #expect(recorder.windowOpens == 1)
            #expect(sut.requestCount == 1)
        }

        @Test("trims whitespace around the copied text")
        func trimsText() async {
            let recorder = Recorder()
            let sut = makeSUT(clipboard: "  Hello\n", recorder: recorder)

            await sut.handleDoubleCopy()

            #expect(recorder.texts == ["Hello"])
        }

        @Test("an empty clipboard does nothing")
        func emptyClipboard() async {
            let recorder = Recorder()
            let sut = makeSUT(clipboard: "", recorder: recorder)

            await sut.handleDoubleCopy()

            #expect(recorder.texts.isEmpty)
            #expect(recorder.windowOpens == 0)
            #expect(sut.requestCount == 0)
        }

        @Test("a whitespace-only clipboard does nothing")
        func whitespaceClipboard() async {
            let recorder = Recorder()
            let sut = makeSUT(clipboard: " \n\t ", recorder: recorder)

            await sut.handleDoubleCopy()

            #expect(recorder.texts.isEmpty)
        }

        @Test("a clipboard without text (e.g. an image) does nothing")
        func nonTextClipboard() async {
            let recorder = Recorder()
            let sut = makeSUT(clipboard: nil, recorder: recorder)

            await sut.handleDoubleCopy()

            #expect(recorder.texts.isEmpty)
            #expect(recorder.windowOpens == 0)
        }

        @Test("still passes the text on when no window opener is attached yet")
        func withoutWindowOpener() async {
            let recorder = Recorder()
            let sut = DoubleCopyCoordinator(
                settleDelay: .zero,
                readClipboard: { "Hi" },
                onText: { recorder.texts.append($0) }
            )

            await sut.handleDoubleCopy()

            #expect(recorder.texts == ["Hi"])
        }

        // MARK: - Monitor lifecycle

        @Test("enabling starts the monitor and disabling stops it")
        func startsAndStops() {
            let sut = makeSUT(clipboard: nil, recorder: Recorder())

            sut.update(isEnabled: true)
            #expect(monitor.isRunning)

            sut.update(isEnabled: false)
            #expect(monitor.isRunning == false)
        }

        @Test("does not start while disabled")
        func notStartedWhenDisabled() {
            let sut = makeSUT(clipboard: nil, recorder: Recorder())

            sut.update(isEnabled: false)

            #expect(monitor.isRunning == false)
        }

        @Test("the monitor runs only with the feature on and the permission granted")
        func followsSettings() throws {
            let suite = "TranslatorTests.\(UUID().uuidString)"
            let defaults = try #require(UserDefaults(suiteName: suite))
            defaults.removePersistentDomain(forName: suite)
            let store = UserDefaultsAppSettingsStore(defaults: defaults)
            Container.shared.appSettingsStore.register { store }
            Container.shared.dockVisibilityService.register { MockDockVisibilityService() }
            Container.shared.launchAtLoginService.register { MockLaunchAtLoginService() }
            Container.shared.screenTextReader.register { MockScreenTextReader() }
            let settings = SettingsViewModel()
            let sut = makeSUT(clipboard: nil, recorder: Recorder())

            sut.observe(settings)
            #expect(monitor.isRunning == false, "off by default")

            monitor.isTrusted = true
            settings.setTranslateOnDoubleCopy(true)
            sut.observe(settings)
            #expect(monitor.isRunning)

            settings.setTranslateOnDoubleCopy(false)
            sut.observe(settings)
            #expect(monitor.isRunning == false)
        }
    }
}
