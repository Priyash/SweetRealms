import SpriteKit
import UIKit

final class GameScene: SKScene {
    var session: GameSession?
    private var firstTouch: GridPoint?
    private var boardRect = CGRect.zero
    private let palette: [GemKind: UIColor] = [
        .ruby: UIColor(red: 1, green: 0.22, blue: 0.38, alpha: 1),
        .sapphire: UIColor(red: 0.20, green: 0.56, blue: 1, alpha: 1),
        .emerald: UIColor(red: 0.15, green: 0.86, blue: 0.57, alpha: 1),
        .citrine: UIColor(red: 1, green: 0.72, blue: 0.18, alpha: 1),
        .amethyst: UIColor(red: 0.68, green: 0.39, blue: 1, alpha: 1),
        .pearl: UIColor(red: 0.52, green: 0.91, blue: 0.96, alpha: 1)
    ]

    override func didMove(to view: SKView) { backgroundColor = .clear; scaleMode = .resizeFill; drawBoard() }
    override func didChangeSize(_ oldSize: CGSize) { drawBoard() }

    func drawBoard() {
        removeAllChildren()
        guard let session else { return }
        let side = min(size.width - 12, size.height - 12)
        let cell = side / CGFloat(GameEngine.size)
        boardRect = CGRect(x: (size.width - side) / 2, y: (size.height - side) / 2, width: side, height: side)
        let frame = SKShapeNode(rect: boardRect.insetBy(dx: -5, dy: -5), cornerRadius: 24)
        frame.fillColor = UIColor(red: 0.11, green: 0.08, blue: 0.25, alpha: 0.94)
        frame.strokeColor = UIColor(red: 0.83, green: 0.68, blue: 1, alpha: 0.8)
        frame.lineWidth = 2.5; frame.glowWidth = 10; addChild(frame)

        for row in 0..<GameEngine.size {
            for col in 0..<GameEngine.size {
                let rect = CGRect(x: boardRect.minX + CGFloat(col) * cell + 2,
                                  y: boardRect.maxY - CGFloat(row + 1) * cell + 2,
                                  width: cell - 4, height: cell - 4)
                let tile = SKShapeNode(rect: rect, cornerRadius: 8)
                tile.fillColor = UIColor(red: 0.20, green: 0.15, blue: 0.36, alpha: 0.75)
                tile.strokeColor = UIColor.white.withAlphaComponent(0.06); tile.lineWidth = 1; addChild(tile)
                if let gem = session.engine.board[row][col] { addGem(gem, row: row, col: col, cell: cell) }
            }
        }
    }

    private func addGem(_ gem: Gem, row: Int, col: Int, cell: CGFloat) {
        let center = CGPoint(x: boardRect.minX + (CGFloat(col) + 0.5) * cell,
                             y: boardRect.maxY - (CGFloat(row) + 0.5) * cell)
        let radius = cell * 0.37
        let color = palette[gem.kind] ?? .white
        let aura = SKShapeNode(circleOfRadius: radius * 1.18)
        aura.position = center; aura.fillColor = color.withAlphaComponent(0.18); aura.strokeColor = .clear; aura.glowWidth = 7; addChild(aura)
        let body = SKShapeNode(path: gemPath(radius: radius))
        body.position = center; body.fillColor = color; body.strokeColor = color.withAlphaComponent(0.95)
        body.lineWidth = 1.4; body.glowWidth = 3; body.name = "gem-\(row)-\(col)"; addChild(body)
        let shine = SKShapeNode(ellipseOf: CGSize(width: radius * 0.78, height: radius * 0.28))
        shine.position = CGPoint(x: center.x - radius * 0.04, y: center.y + radius * 0.43)
        shine.fillColor = UIColor.white.withAlphaComponent(0.58); shine.strokeColor = .clear; shine.zPosition = 2; addChild(shine)
        let facet = SKShapeNode(circleOfRadius: radius * 0.16)
        facet.position = CGPoint(x: center.x + radius * 0.28, y: center.y - radius * 0.2)
        facet.fillColor = UIColor.white.withAlphaComponent(0.22); facet.strokeColor = .clear; facet.zPosition = 2; addChild(facet)
        body.setScale(0.01)
        body.run(.sequence([.wait(forDuration: Double(row) * 0.012), .scale(to: 1, duration: 0.16)]))
        if gem.power != .none {
            let badge = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            badge.text = gem.power == .prism ? "✦" : "✧"
            badge.fontSize = radius * 0.9
            badge.fontColor = .white
            badge.position = CGPoint(x: center.x, y: center.y - radius * 0.28)
            badge.verticalAlignmentMode = .center
            badge.zPosition = 4
            addChild(badge)
        }
    }

    private func gemPath(radius: CGFloat) -> CGPath {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: radius))
        path.addLine(to: CGPoint(x: radius * 0.78, y: radius * 0.36))
        path.addLine(to: CGPoint(x: radius * 0.68, y: -radius * 0.58))
        path.addLine(to: CGPoint(x: 0, y: -radius))
        path.addLine(to: CGPoint(x: -radius * 0.68, y: -radius * 0.58))
        path.addLine(to: CGPoint(x: -radius * 0.78, y: radius * 0.36))
        path.closeSubpath(); return path
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, let point = gridPoint(from: touch.location(in: self)) else { return }
        firstTouch = point
        if session?.selectedBooster == .hammer { session?.use(.hammer, at: point); drawBoard() }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, let first = firstTouch, let second = gridPoint(from: touch.location(in: self)) else { return }
        firstTouch = nil
        if first != second { session?.swap(first, second); drawBoard() }
    }

    private func gridPoint(from location: CGPoint) -> GridPoint? {
        guard boardRect.contains(location) else { return nil }
        let cell = boardRect.width / CGFloat(GameEngine.size)
        let col = Int((location.x - boardRect.minX) / cell)
        let row = GameEngine.size - 1 - Int((location.y - boardRect.minY) / cell)
        guard (0..<8).contains(row), (0..<8).contains(col) else { return nil }
        return GridPoint(row: row, column: col)
    }
}
