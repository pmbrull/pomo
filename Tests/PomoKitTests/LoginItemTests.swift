import Foundation
@testable import PomoKit
import Testing

@Suite("Opening at login")
struct LoginItemTests {
    let item = LoginItem(
        label: "io.umamidata.pomo", executable: "/Applications/pomo.app/Contents/MacOS/pomo"
    )

    @Test("the file tells macOS to open this app once, when somebody logs in")
    func contents() throws {
        #expect(item.fileName == "io.umamidata.pomo.plist")
        let saved = try PropertyListSerialization.propertyList(from: item.contents(), format: nil)
        #expect(try #require(saved as? NSDictionary) == [
            "Label": "io.umamidata.pomo",
            "ProgramArguments": ["/Applications/pomo.app/Contents/MacOS/pomo"],
            "RunAtLoad": true,
            "ProcessType": "Interactive",
            "LimitLoadToSessionType": "Aqua",
        ] as NSDictionary)
    }

    @Test("only a file that opens this very copy counts as switched on")
    func matches() throws {
        #expect(try item.matches(item.contents()))
        let elsewhere = LoginItem(label: item.label, executable: "/Users/me/pomo/.build/pomo.app/pomo")
        #expect(try !item.matches(elsewhere.contents()))
        #expect(!item.matches(Data()))
        #expect(!item.matches(Data("not a property list".utf8)))
    }
}
