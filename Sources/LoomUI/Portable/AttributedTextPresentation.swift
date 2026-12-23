import Foundation
import LoomCore

enum AttributedTextScene {
    static let inkInset = CGSize(width: 2, height: 3)
    static let linkEvent = "attributedTextLink"
    static let document = Document(
        state: [StateSlot(name: "content", initial: .list([])), StateSlot(name: "smooth", initial: .bool(false)), StateSlot(name: "role", initial: .string("none"))],
        exprs: [Expr(code: [.slot(0)]), Expr(code: [.slot(1)]), Expr(code: [.local(0)]), Expr(code: [.slot(2)])],
        actions: [Action(ops: [.emit(name: linkEvent, args: [2])])],
        nodes: [Node(kind: .text, props: [
            Prop(.spans, .expr(0)),
            Prop(.smoothFonts, .expr(1)),
            Prop(.paddingH, .constant(.double(Double(inkInset.width)))),
            Prop(.paddingV, .constant(.double(Double(inkInset.height)))),
            Prop(.accessibilityRole, .expr(3))
        ])],
        handlers: [Handler(name: "link", parameters: 1, action: 0)]
    )

    static func inkFrame(in bounds: CGRect, hasLayout: Bool) -> CGRect {
        hasLayout ? bounds.insetBy(dx: -inkInset.width, dy: -inkInset.height) : .zero
    }
}

final class AttributedTextPresentation<Label: Equatable> {
    struct Source: Equatable {
        let text: Label
        let width: CGFloat
        let lineLimit: Int
        let alignment: LoomTextAlignment

        var layoutWidth: CGFloat { max(width, CGFloat.leastNonzeroMagnitude) }
    }

    struct Render {
        let size: CGSize?
        let content: Value

        func frame(in bounds: CGRect) -> CGRect {
            AttributedTextScene.inkFrame(in: bounds, hasLayout: size != nil)
        }
    }

    private(set) var source: Source?
    private var linkValues: [Any] = []

    func update<Layout>(_ next: Source,
                                 resolve: (Source) -> (links: [Any], layout: Layout?),
                                 register: (Layout) -> (size: CGSize, content: Value),
                                 unregister: () -> Void) -> Render? {
        guard source != next else { return nil }
        source = next
        let result = resolve(next)
        linkValues = result.links
        if let layout = result.layout {
            let registered = register(layout)
            return Render(size: registered.size, content: registered.content)
        }
        unregister()
        return Render(size: nil, content: .list([]))
    }

    func link(for event: String, arguments: [Value]) -> Any? {
        guard event == AttributedTextScene.linkEvent, case let .string(target)? = arguments.first,
              let index = Int(target), linkValues.indices.contains(index) else { return nil }
        return linkValues[index]
    }

    func acceptsLinks(hasHandler: Bool) -> Bool {
        hasHandler && !linkValues.isEmpty
    }

    func accessibilityRole(hasHandler: Bool) -> Value {
        .string(acceptsLinks(hasHandler: hasHandler) ? "" : "none")
    }
}

public final class TextViewFormattedDateData: NSObject {
    public let fullDate: String
    public let menuPick: ((String) -> Void)?

    public init(text _: String, date _: Int32, isRelative _: Bool = false, fullDate: String = "", menuPick: ((String) -> Void)? = nil) {
        self.fullDate = fullDate
        self.menuPick = menuPick
        super.init()
    }
}
