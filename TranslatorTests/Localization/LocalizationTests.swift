import Foundation
import Testing
@testable import Translator

struct LocalizationTests {
    private let missing = "⟪missing⟫"

    private func ukrainianBundle() throws -> Bundle {
        let path = try #require(Bundle.main.path(forResource: "uk", ofType: "lproj"))
        return try #require(Bundle(path: path))
    }

    @Test("the app ships a Ukrainian localization")
    func shipsUkrainian() throws {
        _ = try ukrainianBundle()
    }

    @Test("sidebar, menu and error strings are translated to Ukrainian",
          arguments: [
              "Translate", "History", "Favorites", "Swap Languages", "Read Aloud", "Add to Favorites",
              "Download languages", "Clear history?", "Enter some text to translate.",
              "This language pair is not supported."
          ])
    func translatesKey(_ key: String) throws {
        let bundle = try ukrainianBundle()
        let value = bundle.localizedString(forKey: key, value: missing, table: nil)

        #expect(value != missing)
        #expect(value != key)
    }

    @Test("interpolated strings keep their placeholder in Ukrainian")
    func keepsPlaceholders() throws {
        let bundle = try ukrainianBundle()

        for key in ["Detected: %@", "Language pack is not downloaded: %@.", "No voice is installed for %@."] {
            let value = bundle.localizedString(forKey: key, value: missing, table: nil)
            #expect(value != missing)
            #expect(value.contains("%@"))
        }
    }
}
