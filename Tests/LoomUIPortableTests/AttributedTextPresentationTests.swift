import Foundation
import LoomCore
@testable import LoomUI
import XCTest

final class AttributedTextPresentationTests: XCTestCase {
    private typealias Presentation = AttributedTextPresentation<String>

    func testLayoutRunsOnlyWhenOneOfTheFourInputsChanges() {
        let state = Presentation()
        var widths: [CGFloat] = [], registrations = 0
        func request(_ text: String, _ width: CGFloat, _ limit: Int, _ alignment: LoomTextAlignment) -> Bool {
            let source = Presentation.Source(text: text, width: width, lineLimit: limit, alignment: alignment)
            return state.update(source, resolve: {
                widths.append($0.layoutWidth)
                return ([], $0.text)
            }, register: { _ in
                registrations += 1
                return (.zero, .int(registrations))
            }, unregister: { XCTFail("unexpected unregistration") }) != nil
        }
        XCTAssertNil(state.source)
        XCTAssertTrue(request("abc", -2, 1, .natural))
        XCTAssertFalse(request("abc", -2, 1, .natural))
        XCTAssertTrue(request("abcd", -2, 1, .natural))
        XCTAssertTrue(request("abcd", 100, 1, .natural))
        XCTAssertTrue(request("abcd", 100, 2, .natural))
        XCTAssertTrue(request("abcd", 100, 2, .center))
        XCTAssertFalse(request("abcd", 100, 2, .center))
        XCTAssertEqual(widths, [.leastNonzeroMagnitude, .leastNonzeroMagnitude, 100, 100, 100])
        XCTAssertEqual(registrations, 5)
    }

    func testEmptyLayoutUnregistersAndClearsStaleLinksAndBounds() throws {
        let state = Presentation()
        let payload = NSObject()
        var registrations = 0, removals = 0
        func request(_ text: String) -> Presentation.Render? {
            let source = Presentation.Source(text: text, width: 100, lineLimit: 1, alignment: .natural)
            return state.update(source, resolve: { input -> (links: [Any], layout: Int?) in
                input.text.isEmpty ? ([], nil) : (["first", payload], 12)
            }, register: { height in
                registrations += 1
                return (CGSize(width: 100, height: height), .string("registered"))
            }, unregister: { removals += 1 })
        }
        let first = try XCTUnwrap(request("abc"))
        XCTAssertEqual(first.size, CGSize(width: 100, height: 12))
        XCTAssertEqual(first.content, .string("registered"))
        let bounds = CGRect(x: 10, y: 20, width: 100, height: 12)
        XCTAssertEqual(first.frame(in: bounds), CGRect(x: 8, y: 17, width: 104, height: 18))
        XCTAssertFalse(state.acceptsLinks(hasHandler: false))
        XCTAssertEqual(state.accessibilityRole(hasHandler: false), .string("none"))
        XCTAssertTrue(state.acceptsLinks(hasHandler: true))
        XCTAssertEqual(state.accessibilityRole(hasHandler: true), .string(""))
        XCTAssertTrue((state.link(for: "attributedTextLink", arguments: [.string("1")]) as? NSObject) === payload)
        XCTAssertEqual(state.link(for: "attributedTextLink", arguments: [.string("0"), .string("ignored")]) as? String, "first")
        XCTAssertNil(state.link(for: "other", arguments: [.string("1")]))
        for arguments: [Value] in [[], [.int(1)], [.string("-1")], [.string("2")], [.string("a")]] {
            XCTAssertNil(state.link(for: "attributedTextLink", arguments: arguments))
        }
        let cleared = try XCTUnwrap(request(""))
        XCTAssertNil(cleared.size)
        XCTAssertEqual(cleared.content, .list([]))
        XCTAssertEqual(cleared.frame(in: bounds), .zero)
        XCTAssertNil(state.link(for: "attributedTextLink", arguments: [.string("0")]))
        XCTAssertFalse(state.acceptsLinks(hasHandler: true))
        XCTAssertEqual(state.accessibilityRole(hasHandler: true), .string("none"))
        XCTAssertNil(request(""))
        XCTAssertEqual(registrations, 1)
        XCTAssertEqual(removals, 1)
    }

    func testPortableSceneStartsWithNoContent() {
        let runtime = LoomRuntime(document: AttributedTextScene.document, trust: .app)
        XCTAssertEqual(runtime.value(of: "content"), .list([]))
        XCTAssertEqual(runtime.value(of: "role"), .string("none"))
        XCTAssertEqual(runtime.value(of: "smooth"), .bool(false))
    }
}
