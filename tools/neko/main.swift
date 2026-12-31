// メニューバーに住む猫。1時間ごとに「水を飲もう」と知らせる。
// 夜の21:00から23:00まで、10分ごとに、あくびをしながら「そろそろ閉じる時間だよ」と知らせる。
// 左クリック: また1時間を数え直す / 右クリック: 残り時間と「猫を休ませる」
import AppKit

let checking = CommandLine.arguments.contains("--check")
let interval: TimeInterval = checking ? 2 : 60 * 60

// 茶トラの色
let fur = NSColor(srgbRed: 0.93, green: 0.60, blue: 0.24, alpha: 1)
let stripe = NSColor(srgbRed: 0.70, green: 0.35, blue: 0.10, alpha: 1)
let cream = NSColor(srgbRed: 1.00, green: 0.95, blue: 0.86, alpha: 1)
let nose = NSColor(srgbRed: 0.85, green: 0.45, blue: 0.42, alpha: 1)
let ink = NSColor(srgbRed: 0.18, green: 0.16, blue: 0.15, alpha: 1)

// 茶トラの顔を 18×18 の紙に描く。yawn は 0 = ふつう、1 = 大あくび
func drawFace(yawn y: CGFloat) {
    func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
        NSBezierPath(ovalIn: NSRect(x: x, y: y, width: w, height: h)).fill()
    }
    func line(_ a: NSPoint, _ b: NSPoint, _ width: CGFloat, bend: NSPoint? = nil) {
        let p = NSBezierPath()
        p.lineWidth = width
        p.lineCapStyle = .round
        p.move(to: a)
        if let c = bend { p.curve(to: b, controlPoint1: c, controlPoint2: c) } else { p.line(to: b) }
        p.stroke()
    }
    func pt(_ x: CGFloat, _ y: CGFloat) -> NSPoint { NSPoint(x: x, y: y) }

    fur.set()
    oval(2, 1.5 - y * 1.2, 14, 12 + y * 1.2)
    for ear in [[pt(2.6, 9.0), pt(3.0, 16.8), pt(8.4, 12.8)], [pt(15.4, 9.0), pt(15.0, 16.8), pt(9.6, 12.8)]] {
        let p = NSBezierPath()
        p.move(to: ear[0])
        p.line(to: ear[1])
        p.line(to: ear[2])
        p.close()
        p.fill()
    }
    stripe.setStroke()  // おでこと頬のしま
    line(pt(9, 13.2), pt(9, 10.6), 1.1)
    line(pt(6.6, 12.8), pt(7, 10.8), 1.1)
    line(pt(11.4, 12.8), pt(11, 10.8), 1.1)
    line(pt(2.6, 7.6), pt(4.2, 7.3), 1.1)
    line(pt(15.4, 7.6), pt(13.8, 7.3), 1.1)
    cream.set()
    oval(5.8 - y * 0.3, 2.2 - y * 1.3, 6.4 + y * 0.6, 4.4 + y * 2.5)
    if y > 0.05 {  // 開いた口と舌と、小さな牙
        let w = 1.6 + 2.6 * y, h = 4.0 * y, top: CGFloat = 5.5
        let mouth = NSBezierPath(ovalIn: NSRect(x: 9 - w / 2, y: top - h, width: w, height: h))
        NSGraphicsContext.saveGraphicsState()
        mouth.addClip()
        NSColor(srgbRed: 0.45, green: 0.14, blue: 0.14, alpha: 1).set()
        mouth.fill()
        nose.set()
        oval(9 - w * 0.33, top - h * 1.15, w * 0.66, h * 0.6)
        cream.set()
        for s: CGFloat in [-1, 1] {
            let fang = NSBezierPath()
            fang.move(to: pt(9 + s * w * 0.36, top))
            fang.line(to: pt(9 + s * w * 0.12, top))
            fang.line(to: pt(9 + s * w * 0.24, top - h * 0.32))
            fang.close()
            fang.fill()
        }
        NSGraphicsContext.restoreGraphicsState()
    }
    ink.set()
    for x: CGFloat in [6.1, 11.9] {
        if y < 0.6 {
            let h = 3 * (1 - y)
            oval(x - 1.1, 8.3 - h / 2, 2.2, h)
        } else {  // 閉じた目
            line(pt(x - 1.3, 8.1), pt(x + 1.3, 8.1), 0.6, bend: pt(x, 9.2))
        }
    }
    nose.set()
    oval(8.1, 4.6 + y * 0.9, 1.8, 1.3)
}

func faceImage(_ size: CGFloat = 18, yawn: CGFloat = 0) -> NSImage {
    let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { _ in
        let t = NSAffineTransform()
        t.scale(by: size / 18)
        t.concat()
        drawFace(yawn: yawn)
        return true
    }
    image.accessibilityDescription = "猫"
    return image
}

// 4秒に一度、ゆっくりあくびをする
func yawning(_ time: TimeInterval) -> CGFloat {
    func smooth(_ u: Double) -> CGFloat { let v = CGFloat(max(0, min(1, u))); return v * v * (3 - 2 * v) }
    let t = time.truncatingRemainder(dividingBy: 4)
    return t < 2.7 ? smooth((t - 0.5) / 1.0) : 1 - smooth((t - 2.7) / 0.6)
}

let calendar = Calendar(identifier: .gregorian)
// 夜の知らせ: 21:00 から 23:00 まで、10分ごと（一日の始まりからの分で数える）
let nightStart = 21 * 60, nightEnd = 23 * 60, nightStep = 10
func minuteOfDay(_ date: Date) -> Int {
    calendar.component(.hour, from: date) * 60 + calendar.component(.minute, from: date)
}
func nextNight(after now: Date) -> Date {
    let times = stride(from: nightStart, through: nightEnd, by: nightStep)
    let minute = times.first { $0 > minuteOfDay(now) } ?? nightStart
    return calendar.nextDate(after: now, matching: DateComponents(hour: minute / 60, minute: minute % 60), matchingPolicy: .nextTime)!
}

final class Neko: NSObject, NSApplicationDelegate {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let popover = NSPopover()
    let water = NSViewController(), night = NSViewController()
    let yawner = NSImageView(frame: NSRect(x: 14, y: 12, width: 84, height: 84))
    var next = Date().addingTimeInterval(interval)
    var bedtime = checking ? Date.distantFuture : nextNight(after: Date())
    var sleepy = false  // 夜の知らせを出している間
    var yawnTimer: Timer?

    func applicationDidFinishLaunching(_ note: Notification) {
        let button = item.button!
        button.image = faceImage()
        button.imagePosition = .imageLeading
        button.toolTip = "押すと、また1時間を数え直します"
        button.target = self
        button.action = #selector(clicked)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])

        let drank = NSButton(title: "水を飲もう 💧  飲んだら押してね", target: self, action: #selector(reset))
        drank.isBordered = false
        drank.font = .systemFont(ofSize: 14)
        drank.sizeToFit()
        let box = NSView(frame: drank.frame.insetBy(dx: -14, dy: -10))
        drank.setFrameOrigin(NSPoint(x: 14, y: 10))
        box.addSubview(drank)
        water.view = box

        let words = NSTextField(labelWithString: "そろそろパソコンとスマホを\n閉じる時間だよ")
        words.maximumNumberOfLines = 2
        words.font = .systemFont(ofSize: 14)
        words.sizeToFit()
        words.setFrameOrigin(NSPoint(x: 110, y: 50))
        let goodNight = NSButton(title: "おやすみ", target: self, action: #selector(sayGoodNight))
        goodNight.sizeToFit()
        goodNight.setFrameOrigin(NSPoint(x: 106, y: 12))
        yawner.image = faceImage(84)
        let bed = NSView(frame: NSRect(x: 0, y: 0, width: words.frame.maxX + 16, height: 108))
        [yawner, words, goodNight].forEach(bed.addSubview)
        night.view = bed
        popover.behavior = .applicationDefined  // 押すまで消えない

        // 時計の時刻で比べるので、Mac が眠っていた時間も数に入る
        let timer = Timer(timeInterval: checking ? 0.2 : 5, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(timer, forMode: .common)
    }

    func tick() {
        let now = Date()
        if now >= bedtime {
            // 眠っていた Mac が23時すぎや朝に起きた時は、もう言わない
            let evening = checking || (nightStart...nightEnd).contains(minuteOfDay(now))
            bedtime = checking ? .distantFuture : nextNight(after: now)
            if evening { return showNight() }
        }
        // 夜の知らせを出している間は待って、閉じてから水を知らせる
        guard !sleepy, now >= next else { return }
        next = now.addingTimeInterval(interval)  // 押されなくても、1時間後にまた知らせる
        say(" 水を飲もう", water)
    }

    func say(_ title: String, _ content: NSViewController) {
        let button = item.button!
        button.title = title
        popover.contentViewController = content
        popover.contentSize = content.view.frame.size
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    }

    func showNight() {
        if popover.isShown && !sleepy { next = Date() }  // 水の知らせの途中なら、あとでもう一度出す
        sleepy = true
        say(" そろそろ閉じる時間", night)
        yawnTimer?.invalidate()
        if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            yawner.image = faceImage(84, yawn: 1)
            return
        }
        let began = Date()
        let timer = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in
            self?.yawner.image = faceImage(84, yawn: yawning(Date().timeIntervalSince(began)))
        }
        RunLoop.main.add(timer, forMode: .common)
        yawnTimer = timer
    }

    // 夜の知らせだけを閉じる。水の1時間はそのまま
    @objc func sayGoodNight() {
        sleepy = false
        yawnTimer?.invalidate()
        yawnTimer = nil
        item.button!.title = ""
        popover.close()
    }

    @objc func reset() {
        next = Date().addingTimeInterval(interval)
        item.button!.title = ""
        popover.close()
    }

    @objc func clicked() {
        guard NSApp.currentEvent?.type == .rightMouseUp else { return sleepy ? sayGoodNight() : reset() }
        let menu = NSMenu()
        let left = max(1, Int((next.timeIntervalSinceNow / 60).rounded(.up)))
        menu.addItem(withTitle: "次の水まで あと\(left)分", action: nil, keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "猫を休ませる", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
        let button = item.button!
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height + 4), in: button)
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)  // Dock には出さない
let neko = Neko()
app.delegate = neko

// 動作の確かめ: 1時間を2秒に縮め、知らせる→押す→数え直す、を見る
if checking {
    let out = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent().appendingPathComponent("neko.png")
    func expect(_ ok: Bool, _ what: String) {
        print(ok ? "○" : "×", what)
        if !ok { exit(1) }
    }
    func after(_ s: Double, _ f: @escaping () -> Void) { DispatchQueue.main.asyncAfter(deadline: .now() + s, execute: f) }
    after(1) { expect(!neko.popover.isShown, "時間の前は静か") }
    after(3) {
        expect(neko.popover.isShown && neko.item.button!.title.contains("水を飲もう"), "時間が来たら知らせる")
        neko.item.button!.performClick(nil)
        expect(neko.item.button!.title.isEmpty, "押すと知らせが消える")
        expect(neko.next.timeIntervalSinceNow > interval - 0.5, "押すと数え直す")
        after(1) { expect(!neko.popover.isShown, "数え直しの間は静か") }
        after(3) {
            expect(neko.popover.isShown, "次の時間にまた知らせる")
            let c = { (d: Int, h: Int, m: Int) in calendar.date(from: DateComponents(year: 2027, month: 1, day: d, hour: h, minute: m))! }
            expect(nextNight(after: c(5, 12, 0)) == c(5, 21, 0), "夜の知らせは21:00から")
            expect(nextNight(after: c(5, 21, 0)) == c(5, 21, 10) && nextNight(after: c(5, 21, 17)) == c(5, 21, 20)
                && nextNight(after: c(5, 21, 55)) == c(5, 22, 0), "10分ごとに知らせる")
            expect(nextNight(after: c(5, 22, 50)) == c(5, 23, 0) && nextNight(after: c(5, 23, 0)) == c(6, 21, 0), "23:00で終わり、次は明日")
            neko.bedtime = Date()
        }
        after(5.2) {
            expect(neko.sleepy && neko.popover.contentViewController === neko.night, "時間が来たら夜の知らせを出す")
            expect(neko.yawnTimer != nil, "あくびが動く")
            let view = neko.night.view
            let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
            view.cacheDisplay(in: view.bounds, to: rep)
            try? rep.representation(using: .png, properties: [:])?.write(to: out.deletingLastPathComponent().appendingPathComponent("yoru.png"))
            neko.item.button!.performClick(nil)
            expect(!neko.sleepy && neko.yawnTimer == nil, "押すと夜の知らせが閉じる")
        }
        after(6.5) {
            expect(neko.popover.isShown && neko.popover.contentViewController === neko.water, "待っていた水の知らせも出る")
            exit(0)
        }
    }
    // 絵を見て確かめるための画像
    let rep = NSBitmapImageRep(data: faceImage(180).tiffRepresentation!)!
    try? rep.representation(using: .png, properties: [:])?.write(to: out)
}
app.run()
