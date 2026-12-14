import CoreGraphics
import Testing
@testable import PickmicAppKit

@Suite struct TitleBarInsetTests {
    @Test func figmaTitleBarIs52() {
        #expect(TitleBarInset.figmaTitleBarHeight == 52)
    }

    @Test(arguments: [
        // (native title bar height, expected extra top space)
        (CGFloat(35), CGFloat(17)),
        (CGFloat(28), CGFloat(24)),
        (CGFloat(52), CGFloat(0)),
        (CGFloat(60), CGFloat(0)),   // a taller native bar never gives negative space
    ])
    func topInsetCompletesTheNativeBarToTheFigmaHeight(_ native: CGFloat, _ expected: CGFloat) {
        #expect(TitleBarInset.top(nativeTitleBar: native) == expected)
    }

    @Test func unknownNativeBarAddsNothing() {
        #expect(TitleBarInset.top(nativeTitleBar: nil) == 0)
    }
}
