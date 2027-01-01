import Foundation
import JavaScriptCore
import SwiftUI
import WebKit

/// A ```mermaid block drawn the way Pi Roam's own page draws one: Pele, the renderer its Markdown uses, makes SVG of
/// the Mermaid text in the app's JavaScriptCore, and the drawing is shown in a web view that runs no script and loads
/// nothing. A source that can't be drawn keeps its code block, as Pi Roam keeps its source.
struct DiagramView: View {
    let code: String
    /// The column the answer is read in: a drawing wider than it is drawn again to fit, as Pi Roam's page fits one.
    @State private var width: CGFloat = 0
    @State private var diagram: Diagram?
    @State private var failed = false

    var body: some View {
        Group {
            if let diagram {
                Drawing(diagram: diagram, width: width)
            } else if failed {
                CodeBlock(code: code)
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .accessibilityLabel("Drawing diagram")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .task(id: DiagramAsk(code: code, width: Int(max(0, width.rounded(.down))))) {
            let column = Int(width.rounded(.down))
            guard column >= 1 else { return }
            failed = false
            let drawn = await DiagramRenderer.shared.render(code, maxWidth: column)
            guard !Task.isCancelled else { return }
            if let drawn { diagram = drawn } else { failed = true }
        }
    }
}

/// What a draw is asked for: the source, and the column it is fitted to.
private nonisolated struct DiagramAsk: Hashable, Sendable {
    let code: String
    let width: Int
}

/// A diagram Pele drew: its SVG, the size it was drawn at, and its kind ("flowchart", "sequence", …).
nonisolated struct Diagram: Equatable, Sendable {
    let svg: String
    let width: Double
    let height: Double
    let type: String

    /// The renderer's JSON answer: `{ svg, width, height, type }` when it drew one, `{ error }` when it could not.
    init?(reply: String) {
        guard let data = reply.data(using: .utf8),
              let answer = try? JSONDecoder().decode(DiagramReply.self, from: data),
              let svg = answer.svg, !svg.isEmpty,
              let width = answer.width, let height = answer.height, width > 0, height > 0 else { return nil }
        self.init(svg: svg, width: width, height: height, type: answer.type ?? "diagram")
    }

    private init(svg: String, width: Double, height: Double, type: String) {
        self.svg = svg
        self.width = width
        self.height = height
        self.type = type
    }

}

private nonisolated struct DiagramReply: Decodable {
    let svg: String?
    let width: Double?
    let height: Double?
    let type: String?
}

extension Diagram {
    /// Its kind as a reader says it: "Flowchart", "Sequence", "Pie", …
    var kind: String { type.replacingOccurrences(of: "-", with: " ").capitalized }

    /// The words in the drawing's labels, for a reader who can't see it.
    var words: String {
        var seen = Set<String>()
        var labels: [String] = []
        for match in svg.matches(of: #/<text\b[^>]*>([^<]*)</text>/#) {
            var text = String(match.output.1)
            for (entity, word) in [("&amp;", "&"), ("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&#39;", "'"), ("&apos;", "'"), ("&nbsp;", " ")] {
                text = text.replacingOccurrences(of: entity, with: word)
            }
            text = text.trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty, seen.insert(text).inserted, labels.count < 24 { labels.append(text) }
        }
        let joined = labels.joined(separator: ", ")
        return joined.count > 240 ? String(joined.prefix(239)) + "…" : joined
    }
}

/// The drawn SVG in a web view that only shows it, with its kind and the words inside it for VoiceOver.
private struct Drawing: View {
    let diagram: Diagram
    /// The column it was drawn for: a web view asks for no size of its own, so it is given the one laid out for it.
    let width: CGFloat

    var body: some View {
        DiagramWebView(html: DiagramWebView.html(svg: diagram.svg))
            .frame(width: width, height: CGFloat(diagram.height), alignment: .topLeading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(diagram.kind) diagram")
            .accessibilityValue(diagram.words)
            .accessibilityIdentifier("mermaid-diagram")
    }
}

/// SVG in a web view that only shows it: no script, nothing loaded from anywhere, no scroll and no touch (the answer's
/// own scroll view moves it).
private struct DiagramWebView: UIViewRepresentable {
    let html: String

    func makeCoordinator() -> Coordinator { Coordinator(html: html) }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = false
        let view = WKWebView(frame: .zero, configuration: configuration)
        view.isOpaque = false
        view.backgroundColor = .clear
        view.scrollView.isScrollEnabled = false
        view.scrollView.bounces = false
        view.scrollView.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        view.loadHTMLString(html, baseURL: nil)
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {
        guard context.coordinator.html != html else { return }
        context.coordinator.html = html
        view.loadHTMLString(html, baseURL: nil)
    }

    /// The web view takes the size it is given: a web view asks for none of its own, and a drawing is laid out by the
    /// column it was drawn for.
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: WKWebView, context: Context) -> CGSize? {
        guard let width = proposal.width, let height = proposal.height else { return nil }
        return CGSize(width: width, height: height)
    }

    final class Coordinator {
        var html: String
        init(html: String) { self.html = html }
    }

    /// The page around one drawing: the app's colours for Pele's variables by day and by night, a policy that allows
    /// nothing but its inline style, and the drawing itself.
    static func html(svg: String) -> String {
        """
        <!doctype html>
        <html>
        <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'">
        <style>
        :root { color-scheme: light dark; \(DiagramColors.variables(.light)) }
        @media (prefers-color-scheme: dark) { :root { \(DiagramColors.variables(.dark)) } }
        html, body { margin: 0; padding: 0; background: var(--pele-bg); }
        svg { display: block; max-width: 100%; height: auto; }
        </style>
        </head>
        <body>\(svg)</body>
        </html>
        """
    }
}

/// Pele's colours as the app has them: Pi Roam's page maps them to its tokens (the `--pele-*` variables in
/// elanor-markdown's diagram style), and the app maps them to its canvas and the system's label and fill colours.
private enum DiagramColors {
    static func variables(_ style: UIUserInterfaceStyle) -> String {
        let traits = UITraitCollection(userInterfaceStyle: style)
        func value(_ color: UIColor) -> String {
            let resolved = color.resolvedColor(with: traits)
            var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
            resolved.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
            return String(format: "rgba(%d, %d, %d, %.3f)", Int((red * 255).rounded()), Int((green * 255).rounded()), Int((blue * 255).rounded()), Double(alpha))
        }
        let colors: [(name: String, color: UIColor)] = [
            ("--pele-bg", Look.canvasColor),
            ("--pele-fg", .label),
            ("--pele-fg-on-light", .black),
            ("--pele-fg-on-dark", .white),
            ("--pele-muted", .secondaryLabel),
            ("--pele-line", .separator),
            ("--pele-surface", .secondarySystemFill),
            ("--pele-surface-alt", .tertiarySystemFill),
            ("--pele-border", .separator),
            ("--pele-accent", .systemBlue),
            ("--pele-critical", .systemRed),
            ("--pele-error", .systemRed),
            ("--pele-series-1", .systemBlue),
            ("--pele-series-2", .systemGreen),
            ("--pele-series-3", .systemOrange),
            ("--pele-series-4", .systemPurple),
            ("--pele-series-5", .systemPink),
            ("--pele-series-6", .systemTeal),
            ("--pele-series-7", .systemYellow),
            ("--pele-series-8", .systemIndigo),
        ]
        let declarations = colors.map { "\($0.name): \(value($0.color));" }
        return (declarations + ["--pele-font: -apple-system, sans-serif;", "--pele-font-mono: ui-monospace, monospace;"]).joined(separator: " ")
    }
}

/// The one JavaScript context Pele draws in: loaded once with Pele and the renderer's own script, it turns the source
/// of a ```mermaid block into SVG for the views that show diagrams. A source it can't draw (`nil`) leaves the code.
@MainActor
final class DiagramRenderer {
    static let shared = DiagramRenderer()

    private var context: JSContext?
    private let cache = NSCache<NSString, NSString>()

    private init() {}

    /// `code` drawn as SVG, fitted to `maxWidth` points; `nil` when it can't be drawn and the source should show.
    func render(_ code: String, maxWidth: Int) async -> Diagram? {
        let key = "\(maxWidth)\n\(code)" as NSString
        if let kept = cache.object(forKey: key), let diagram = Diagram(reply: kept as String) { return diagram }
        guard let context = context ?? load(),
              let draw = context.objectForKeyedSubscript("pimDiagram"),
              let drawn = draw.call(withArguments: [code, maxWidth]),
              let reply = drawn.toString(),
              let diagram = Diagram(reply: reply) else { return nil }
        cache.setObject(reply as NSString, forKey: key)
        return diagram
    }

    /// A context with Pele and `diagram-renderer.js` run in it, kept for the next drawing.
    private func load() -> JSContext? {
        guard let pele = text("pele.global", "js"), let script = text("diagram-renderer", "js"), let context = JSContext() else { return nil }
        context.exceptionHandler = { _, _ in }
        context.evaluateScript(pele)
        context.evaluateScript(script)
        guard context.objectForKeyedSubscript("pimDiagram") != nil else { return nil }
        self.context = context
        return context
    }

    private func text(_ name: String, _ ext: String) -> String? {
        guard let url = Bundle.main.url(forResource: name, withExtension: ext) else { return nil }
        return try? String(contentsOf: url, encoding: .utf8)
    }
}
