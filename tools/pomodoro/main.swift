// 25分の作業と5分の休みを、交互に数える小さな窓。
// いつも手前に出る。「畳む」で小さくなり、休みの間は猫が伸びをする。
import AppKit

let checking = CommandLine.arguments.contains("--check")
let workTime: TimeInterval = checking ? 4 : 25 * 60
let restTime: TimeInterval = checking ? 8 : 5 * 60

let ink = NSColor(srgbRed: 0.18, green: 0.16, blue: 0.15, alpha: 1)
// 茶トラの色
let fur = NSColor(srgbRed: 0.93, green: 0.60, blue: 0.24, alpha: 1)
let stripe = NSColor(srgbRed: 0.70, green: 0.35, blue: 0.10, alpha: 1)
let cream = NSColor(srgbRed: 1.00, green: 0.95, blue: 0.86, alpha: 1)
let nose = NSColor(srgbRed: 0.85, green: 0.45, blue: 0.42, alpha: 1)
let furFar = NSColor(srgbRed: 0.78, green: 0.46, blue: 0.16, alpha: 1)
let workPaper = NSColor(srgbRed: 0.99, green: 0.96, blue: 0.90, alpha: 1)
let restPaper = NSColor(srgbRed: 0.86, green: 0.94, blue: 0.88, alpha: 1)

// 猫の姿勢。160×100 の紙の上の点で表し、姿勢と姿勢の間をなめらかにつなぐ
struct Pose {
    var chest, hip, front, hind, head, tailBend, tailTip: NSPoint
    var eye: CGFloat  // 1 = 開く、0 = 閉じる

    func mix(_ o: Pose, _ t: CGFloat) -> Pose {
        func m(_ a: NSPoint, _ b: NSPoint) -> NSPoint { NSPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t) }
        return Pose(chest: m(chest, o.chest), hip: m(hip, o.hip), front: m(front, o.front), hind: m(hind, o.hind),
                    head: m(head, o.head), tailBend: m(tailBend, o.tailBend), tailTip: m(tailTip, o.tailTip),
                    eye: eye + (o.eye - eye) * t)
    }
}
func pt(_ x: CGFloat, _ y: CGFloat) -> NSPoint { NSPoint(x: x, y: y) }
let loaf = Pose(chest: pt(58, 27), hip: pt(104, 27), front: pt(50, 14), hind: pt(108, 14),
                head: pt(44, 48), tailBend: pt(142, 12), tailTip: pt(138, 30), eye: 1)
let stand = Pose(chest: pt(56, 44), hip: pt(106, 45), front: pt(54, 12), hind: pt(110, 12),
                 head: pt(40, 64), tailBend: pt(140, 46), tailTip: pt(146, 70), eye: 1)
let bow = Pose(chest: pt(52, 26), hip: pt(108, 52), front: pt(12, 13), hind: pt(112, 12),
               head: pt(36, 40), tailBend: pt(140, 62), tailTip: pt(132, 92), eye: 0)

// 休みの動き: 丸まる → 立つ → ぐーっと伸びる → 戻る（7秒でひと回り）
func stretching(_ time: TimeInterval) -> Pose {
    let keys: [(Double, Pose)] = [(0, loaf), (0.6, loaf), (1.6, stand), (2.0, stand), (3.2, bow),
                                  (5.0, bow), (6.0, stand), (7.0, loaf)]
    let t = time.truncatingRemainder(dividingBy: 7)
    let i = keys.lastIndex { $0.0 <= t }!
    guard i + 1 < keys.count else { return loaf }
    let u = CGFloat((t - keys[i].0) / (keys[i + 1].0 - keys[i].0))
    var pose = keys[i].1.mix(keys[i + 1].1, u * u * (3 - 2 * u))
    if i == 4 {  // 伸びきったところで、ぷるぷるして、しっぽを揺らす
        pose.front.x -= CGFloat(sin(t * 30)) * 0.6
        pose.tailTip.x += CGFloat(sin((t - 3.2) * 5)) * 5
    }
    return pose
}

final class CatView: NSView {
    var pose = loaf { didSet { needsDisplay = true } }

    override func draw(_ dirty: NSRect) {
        let k = min(bounds.width / 160, bounds.height / 100)
        let t = NSAffineTransform()
        t.translateX(by: (bounds.width - 160 * k) / 2, yBy: (bounds.height - 100 * k) / 2)
        t.scale(by: k)
        t.concat()

        func stroke(_ a: NSPoint, _ b: NSPoint, _ width: CGFloat, bend: NSPoint? = nil) {
            let p = NSBezierPath()
            p.lineWidth = width
            p.lineCapStyle = .round
            p.move(to: a)
            if let c = bend { p.curve(to: b, controlPoint1: c, controlPoint2: c) } else { p.line(to: b) }
            p.stroke()
        }
        let p = pose
        furFar.setStroke()  // 奥の足
        stroke(p.chest, pt(p.front.x + 9, p.front.y + 1), 8)
        stroke(p.hip, pt(p.hind.x - 10, p.hind.y + 1), 8)
        fur.set()
        let tailRoot = pt(p.hip.x + 8, p.hip.y + 3)
        stroke(tailRoot, p.tailTip, 7, bend: p.tailBend)
        let rings = NSBezierPath()  // しっぽの輪
        rings.lineWidth = 7
        rings.setLineDash([4, 7], count: 2, phase: 0)
        rings.move(to: tailRoot)
        rings.curve(to: p.tailTip, controlPoint1: p.tailBend, controlPoint2: p.tailBend)
        stripe.setStroke()
        rings.stroke()
        fur.set()
        stroke(p.chest, p.hip, 30)
        stroke(p.chest, p.front, 9)
        stroke(p.hip, p.hind, 10)
        cream.setStroke()  // 白い足先
        stroke(pt(p.front.x - 1, p.front.y), p.front, 9)
        stroke(pt(p.hind.x - 1, p.hind.y), p.hind, 10)
        stripe.setStroke()  // 背中のしま。体の傾きに合わせる
        let dx = p.hip.x - p.chest.x, dy = p.hip.y - p.chest.y, long = hypot(dx, dy)
        for t: CGFloat in [0.32, 0.54, 0.76, 0.98] {
            let c = pt(p.chest.x + dx * t, p.chest.y + dy * t)
            stroke(pt(c.x - dy / long * 12.5, c.y + dx / long * 12.5), pt(c.x - dy / long * 3, c.y + dx / long * 3), 4)
        }
        fur.set()
        stroke(p.chest, p.head, 16)

        let h = p.head
        NSBezierPath(ovalIn: NSRect(x: h.x - 17, y: h.y - 14, width: 34, height: 28)).fill()
        for s: CGFloat in [-1, 1] {
            let ear = NSBezierPath()
            ear.move(to: pt(h.x + s * 16, h.y + 3))
            ear.line(to: pt(h.x + s * 15, h.y + 23))
            ear.line(to: pt(h.x + s * 3, h.y + 12))
            ear.close()
            ear.fill()
        }
        stripe.setStroke()  // おでこと頬のしま
        for s: CGFloat in [-1, 0, 1] { stroke(pt(h.x + s * 5, h.y + 12 - abs(s)), pt(h.x + s * 4.5, h.y + 7.5), 2.2) }
        for s: CGFloat in [-1, 1] { stroke(pt(h.x + s * 15.5, h.y - 1), pt(h.x + s * 12, h.y - 1.5), 2) }
        cream.set()
        NSBezierPath(ovalIn: NSRect(x: h.x - 7, y: h.y - 12.5, width: 14, height: 9.5)).fill()
        ink.set()
        for s: CGFloat in [-1, 1] {
            let e = pt(h.x + s * 7, h.y + 1)
            if p.eye > 0.3 {
                NSBezierPath(ovalIn: NSRect(x: e.x - 2.3, y: e.y - 3.2 * p.eye, width: 4.6, height: 6.4 * p.eye)).fill()
            } else {  // 気持ちよく閉じた目
                stroke(pt(e.x - 3, e.y), pt(e.x + 3, e.y), 1.6, bend: pt(e.x, e.y - 3))
            }
        }
        nose.set()
        NSBezierPath(ovalIn: NSRect(x: h.x - 1.6, y: h.y - 6, width: 3.2, height: 2.4)).fill()
    }
}

// ほかのアプリを使っている最中でも、一度で押せるボタン
final class TapButton: NSButton {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

final class Pomodoro: NSObject, NSApplicationDelegate {
    let full = NSSize(width: 208, height: 196), small = NSSize(width: 142, height: 38)
    let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    let paper = NSView(), cat = CatView()
    let phase = NSTextField(labelWithString: ""), clock = NSTextField(labelWithString: "")
    var pauseButton, againButton, foldButton, quitButton: NSButton!

    var resting = false, folded = false, paused = false
    var end = Date().addingTimeInterval(workTime)
    var left = workTime  // 止めている間の残り
    var restBegan = Date()
    var animation: Timer?

    func button(_ title: String, _ action: Selector, _ help: String) -> NSButton {
        let b = TapButton(title: title, target: self, action: action)
        b.isBordered = false
        b.font = .systemFont(ofSize: 12)
        b.toolTip = help
        b.setAccessibilityLabel(help)
        paper.addSubview(b)
        return b
    }

    func applicationDidFinishLaunching(_ note: Notification) {
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.hidesOnDeactivate = false
        panel.isMovableByWindowBackground = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.appearance = NSAppearance(named: .aqua)
        panel.title = "作業と休み"
        paper.wantsLayer = true
        paper.layer?.cornerRadius = 14
        panel.contentView = paper

        phase.alignment = .center
        phase.font = .systemFont(ofSize: 12)
        phase.textColor = ink
        clock.alignment = .center
        clock.textColor = ink
        [cat, phase, clock].forEach(paper.addSubview)
        pauseButton = button("止める", #selector(togglePause), "数えるのを止める・続ける")
        againButton = button("最初から", #selector(startOver), "作業の25分から数え直す")
        foldButton = button("畳む", #selector(toggleFold), "小さく畳む・広げる")
        quitButton = button("終わる", #selector(quit), "窓を閉じて終わる")

        let screen = NSScreen.main?.visibleFrame ?? .zero
        panel.setFrame(NSRect(x: screen.maxX - full.width - 20, y: screen.maxY - full.height - 20,
                              width: full.width, height: full.height), display: false)
        layout()
        begin(rest: false)
        panel.orderFrontRegardless()
        let timer = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(timer, forMode: .common)
    }

    func layout() {
        let size = folded ? small : full
        // 右上の角を動かさずに大きさを変え、画面からはみ出たら戻す
        var f = NSRect(x: panel.frame.maxX - size.width, y: panel.frame.maxY - size.height, width: size.width, height: size.height)
        if let s = (panel.screen ?? NSScreen.main)?.visibleFrame {
            f.origin.x = max(s.minX, min(f.minX, s.maxX - f.width))
            f.origin.y = max(s.minY, min(f.minY, s.maxY - f.height))
        }
        panel.setFrame(f, display: true)
        [phase, pauseButton, againButton, quitButton].forEach { $0!.isHidden = folded }
        foldButton.title = folded ? "広げる" : "畳む"
        clock.font = .monospacedDigitSystemFont(ofSize: folded ? 15 : 32, weight: .medium)
        if folded {
            cat.frame = NSRect(x: 5, y: 4, width: 46, height: 30)
            clock.frame = NSRect(x: 48, y: 9, width: 50, height: 20)
            foldButton.frame = NSRect(x: 96, y: 8, width: 42, height: 22)
        } else {
            cat.frame = NSRect(x: 24, y: 90, width: 160, height: 100)
            phase.frame = NSRect(x: 10, y: 72, width: 188, height: 17)
            clock.frame = NSRect(x: 10, y: 33, width: 188, height: 40)
            for (i, b) in [pauseButton!, againButton!, foldButton!, quitButton!].enumerated() {
                b.frame = NSRect(x: 6 + CGFloat(i) * 49, y: 8, width: 49, height: 22)
            }
        }
        panel.invalidateShadow()
    }

    func begin(rest: Bool) {
        resting = rest
        paused = false
        left = rest ? restTime : workTime
        end = Date().addingTimeInterval(left)
        restBegan = Date()
        paper.layer?.backgroundColor = (rest ? restPaper : workPaper).cgColor
        cat.pose = loaf
        animate()
        show()
    }

    // 動くのは休みの間だけ。作業中は静かに丸まっている
    func animate() {
        animation?.invalidate()
        animation = nil
        guard resting, !paused else { return }
        if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            cat.pose = bow  // 「視差効果を減らす」の人には、伸びた絵を止めて見せる
            return
        }
        let timer = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.cat.pose = stretching(Date().timeIntervalSince(self.restBegan))
        }
        RunLoop.main.add(timer, forMode: .common)
        animation = timer
    }

    func tick() {
        guard !paused else { return }
        left = end.timeIntervalSinceNow
        if left <= 0 { begin(rest: !resting) } else { show() }
    }

    func show() {
        let s = Int(max(0, left).rounded(.up))
        clock.stringValue = String(format: "%02d:%02d", s / 60, s % 60)
        phase.stringValue = (resting ? "休み。いっしょに伸びよう" : "作業の時間") + (paused ? "（止めています）" : "")
        pauseButton.title = paused ? "続ける" : "止める"
    }

    @objc func togglePause() {
        if paused { end = Date().addingTimeInterval(left) } else { left = max(0, end.timeIntervalSinceNow) }
        paused.toggle()
        animate()
        show()
    }
    @objc func startOver() { begin(rest: false) }
    @objc func toggleFold() { folded.toggle(); layout() }
    @objc func quit() { NSApp.terminate(nil) }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let pomodoro = Pomodoro()
app.delegate = pomodoro

// 動作の確かめ: 25分を4秒、5分を8秒に縮めて、ひと回り見る
if checking {
    let p = pomodoro
    func expect(_ ok: Bool, _ what: String) {
        print(ok ? "○" : "×", what)
        if !ok { exit(1) }
    }
    func after(_ s: Double, _ f: @escaping () -> Void) { DispatchQueue.main.asyncAfter(deadline: .now() + s, execute: f) }
    let dir = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent()
    func picture(_ name: String) {
        let rep = p.paper.bitmapImageRepForCachingDisplay(in: p.paper.bounds)!
        p.paper.cacheDisplay(in: p.paper.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: dir.appendingPathComponent(name))
    }
    var held = ""
    after(0.5) {
        expect(p.panel.isVisible && p.panel.level == .floating, "手前に出ている")
        expect(!p.resting && p.animation == nil, "作業から始まり、猫は静か")
        picture("work.png")
        p.pauseButton.performClick(nil)
        held = p.clock.stringValue
    }
    after(2.5) {
        expect(p.paused && p.clock.stringValue == held, "止めると残りが減らない")
        p.pauseButton.performClick(nil)
        expect(!p.paused, "続けられる")
        p.foldButton.performClick(nil)
        expect(p.panel.frame.size == p.small && p.pauseButton.isHidden, "小さく畳める")
        p.foldButton.performClick(nil)
        expect(p.panel.frame.size == p.full && !p.pauseButton.isHidden, "また広げられる")
    }
    after(7) { expect(p.resting && p.animation != nil, "作業のあと休みに入り、猫が動く") }
    // 休みはおよそ 6.0〜6.3 秒目に始まる
    after(8.1) { picture("rest-stand.png") }
    after(10.2) {
        expect(p.cat.pose.eye < 0.1, "猫が伸びをしている")
        picture("rest-stretch.png")
        p.foldButton.performClick(nil)
        picture("folded.png")
        p.foldButton.performClick(nil)
    }
    after(15.2) {
        expect(!p.resting && p.animation == nil, "休みのあと、また作業に戻る")
        p.againButton.performClick(nil)
        expect(!p.resting && p.left > workTime - 0.5, "最初から数え直せる")
        exit(0)
    }
}
app.run()
