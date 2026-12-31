// 画面の右下に座る猫。次の予定の名前と、始まるまでの時間を出す。
// 予定は Mac のカレンダーに入っている Google の予定から読む（読むだけで、書きかえない）。
// 読めない時は、my-page の yotei.txt を読む。
import AppKit
import EventKit

struct Plan { var name: String; var start: Date }

// yotei.txt を読む。「2027-01-05 14:00 名前」はその日、「14:00 名前」は毎日。# の行は飛ばす
func parse(_ text: String, now: Date) -> (plans: [Plan], badLines: [Int]) {
    var plans: [Plan] = [], bad: [Int] = []
    let cal = Calendar(identifier: .gregorian)
    let wide: [Character: Character] = ["：": ":", "／": "/", "－": "-", "＃": "#"]
    // 日付と時刻は全角でも読めるようにする（名前には触らない）
    func narrow(_ s: Substring) -> String {
        String(s.map { c in wide[c] ?? (c.wholeNumberValue.flatMap { (0...9).contains($0) ? Character(String($0)) : nil } ?? c) })
    }
    func numbers(_ s: String, _ separators: String, _ count: Int) -> [Int]? {
        let parts = s.split(whereSeparator: { separators.contains($0) }).map { Int($0) }
        return parts.count == count && !parts.contains(nil) ? parts.map { $0! } : nil
    }
    for (i, raw) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
        let line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if line.isEmpty || line.hasPrefix("#") || line.hasPrefix("＃") { continue }
        let words = line.split(maxSplits: 2, whereSeparator: \.isWhitespace)
        if words.count == 3, let d = numbers(narrow(words[0]), "-/", 3), let t = numbers(narrow(words[1]), ":", 2) {
            let c = DateComponents(calendar: cal, year: d[0], month: d[1], day: d[2], hour: t[0], minute: t[1])
            if c.isValidDate, let date = c.date { plans.append(Plan(name: String(words[2]), start: date)); continue }
        } else if words.count >= 2, let t = numbers(narrow(words[0]), ":", 2), (0...23).contains(t[0]), (0...59).contains(t[1]) {
            let name = words.dropFirst().joined(separator: " ")
            for day in 0...1 {
                let base = cal.date(byAdding: .day, value: day, to: now)!
                if let date = cal.date(bySettingHour: t[0], minute: t[1], second: 0, of: base) { plans.append(Plan(name: name, start: date)) }
            }
            continue
        }
        bad.append(i + 1)
    }
    return (plans, bad)
}

// 始まって1分の間は「いま」として残す
func nextPlan(_ plans: [Plan], now: Date) -> Plan? {
    plans.filter { $0.start > now.addingTimeInterval(-60) }.min { $0.start < $1.start }
}

func wait(_ start: Date, now: Date) -> String {
    let s = start.timeIntervalSince(now)
    if s <= 0 { return "いま始まるよ" }
    let m = Int((s / 60).rounded(.up))
    if m < 60 { return "あと\(m)分" }
    if m < 24 * 60 { return "あと\(m / 60)時間" + (m % 60 == 0 ? "" : "\(m % 60)分") }
    return "あと\(m / 1440)日" + (m % 1440 / 60 == 0 ? "" : "\(m % 1440 / 60)時間")
}

func clockText(_ date: Date, now: Date) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "ja_JP")
    f.calendar = Calendar(identifier: .gregorian)
    f.dateFormat = Calendar.current.isDate(date, inSameDayAs: now) ? "H:mm" : "M/d H:mm"
    return f.string(from: date)
}

let ink = NSColor(srgbRed: 0.18, green: 0.16, blue: 0.15, alpha: 1)
// 茶トラの色
let fur = NSColor(srgbRed: 0.93, green: 0.60, blue: 0.24, alpha: 1)
let stripe = NSColor(srgbRed: 0.70, green: 0.35, blue: 0.10, alpha: 1)
let cream = NSColor(srgbRed: 1.00, green: 0.95, blue: 0.86, alpha: 1)
let nose = NSColor(srgbRed: 0.85, green: 0.45, blue: 0.42, alpha: 1)
let paperColor = NSColor(srgbRed: 0.99, green: 0.96, blue: 0.90, alpha: 1)
let soonColor = NSColor(srgbRed: 1.00, green: 0.86, blue: 0.70, alpha: 1)

// 前を向いて座る猫（60×70 の紙に描く）
final class CatView: NSView {
    override func draw(_ dirty: NSRect) {
        let k = min(bounds.width / 60, bounds.height / 70)
        let t = NSAffineTransform()
        t.scale(by: k)
        t.concat()
        fur.set()
        let tail = NSBezierPath()
        tail.lineWidth = 6
        tail.lineCapStyle = .round
        tail.move(to: NSPoint(x: 38, y: 7))
        tail.curve(to: NSPoint(x: 53, y: 28), controlPoint1: NSPoint(x: 58, y: 3), controlPoint2: NSPoint(x: 57, y: 18))
        tail.stroke()
        stripe.setStroke()  // しっぽの輪
        tail.lineCapStyle = .butt
        tail.setLineDash([3.5, 6], count: 2, phase: 0)
        tail.stroke()
        fur.set()
        let body = NSBezierPath()
        body.move(to: NSPoint(x: 20, y: 38))
        body.curve(to: NSPoint(x: 14, y: 4), controlPoint1: NSPoint(x: 12, y: 28), controlPoint2: NSPoint(x: 5, y: 8))
        body.line(to: NSPoint(x: 42, y: 4))
        body.curve(to: NSPoint(x: 36, y: 38), controlPoint1: NSPoint(x: 51, y: 8), controlPoint2: NSPoint(x: 44, y: 28))
        body.close()
        body.fill()
        func line(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ width: CGFloat) {
            let p = NSBezierPath()
            p.lineWidth = width
            p.lineCapStyle = .round
            p.move(to: NSPoint(x: x1, y: y1))
            p.line(to: NSPoint(x: x2, y: y2))
            p.stroke()
        }
        stripe.setStroke()  // 脇のしま
        for (y, x) in [(12.0, 11.5), (18.5, 12.5), (25.0, 14.8)] as [(CGFloat, CGFloat)] {
            line(x, y, x + 5, y - 1, 2.6)
            line(56 - x, y, 51 - x, y - 1, 2.6)
        }
        cream.set()  // 白いおなか
        NSBezierPath(ovalIn: NSRect(x: 20, y: 5, width: 16, height: 25)).fill()
        fur.set()
        NSBezierPath(ovalIn: NSRect(x: 10, y: 28, width: 36, height: 29)).fill()
        for s: CGFloat in [-1, 1] {
            let ear = NSBezierPath()
            ear.move(to: NSPoint(x: 28 + s * 17, y: 44))
            ear.line(to: NSPoint(x: 28 + s * 16, y: 67))
            ear.line(to: NSPoint(x: 28 + s * 3, y: 55))
            ear.close()
            ear.fill()
        }
        stripe.setStroke()  // おでこと頬のしま
        line(28, 54.5, 28, 49.5, 2.2)
        line(23, 54, 23.6, 50, 2.2)
        line(33, 54, 32.4, 50, 2.2)
        line(12, 41, 15.5, 40.5, 2)
        line(44, 41, 40.5, 40.5, 2)
        cream.set()
        NSBezierPath(ovalIn: NSRect(x: 20.5, y: 29.5, width: 15, height: 10)).fill()
        ink.set()
        for x: CGFloat in [18.5, 32.5] { NSBezierPath(ovalIn: NSRect(x: x, y: 39, width: 5, height: 7)).fill() }
        nose.set()
        NSBezierPath(ovalIn: NSRect(x: 26.2, y: 34.5, width: 3.6, height: 2.6)).fill()
    }
}

final class Yotei: NSObject, NSApplicationDelegate {
    let bundle = Bundle.main.bundleURL  // my-page/tools/yotei/build/Yotei.app
    lazy var file = bundle.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().appendingPathComponent("yotei.txt")
    let checking: Bool
    let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 236, height: 66),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    let paper = NSView()
    let name = NSTextField(labelWithString: ""), time = NSTextField(labelWithString: "")
    var store = EKEventStore()
    var plans: [Plan] = []
    var source = ""  // 今どこから読んでいるか。右クリックで見える

    init(checking: Bool) { self.checking = checking }

    func applicationDidFinishLaunching(_ note: Notification) {
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.hidesOnDeactivate = false
        panel.isMovableByWindowBackground = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.appearance = NSAppearance(named: .aqua)
        panel.title = "次の予定"
        paper.wantsLayer = true
        paper.layer?.cornerRadius = 14
        panel.contentView = paper
        let cat = CatView(frame: NSRect(x: 8, y: 4, width: 50, height: 58))
        name.frame = NSRect(x: 64, y: 34, width: 162, height: 19)
        name.font = .systemFont(ofSize: 13, weight: .medium)
        name.lineBreakMode = .byTruncatingTail
        time.frame = NSRect(x: 64, y: 13, width: 166, height: 18)
        time.font = .monospacedDigitSystemFont(ofSize: 12, weight: .regular)
        for label in [name, time] { label.textColor = ink }
        [cat, name, time].forEach(paper.addSubview)
        let menu = NSMenu()
        menu.delegate = self
        paper.menu = menu
        for v in [cat, name, time] { v.menu = menu }

        toCorner()
        if checking { return }
        NotificationCenter.default.addObserver(self, selector: #selector(toCorner),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(reload), name: .EKEventStoreChanged, object: nil)
        reload()
        panel.orderFrontRegardless()
        if EKEventStore.authorizationStatus(for: .event) == .notDetermined {
            NSApp.activate(ignoringOtherApps: true)
            store.requestFullAccessToEvents { [weak self] _, _ in
                DispatchQueue.main.async {
                    self?.store = EKEventStore()
                    self?.reload()
                }
            }
        }
        for (every, action) in [(5.0, #selector(refresh)), (30.0, #selector(reload))] {
            RunLoop.main.add(Timer(timeInterval: every, target: self, selector: action, userInfo: nil, repeats: true), forMode: .common)
        }
    }

    @objc func toCorner() {
        guard let s = NSScreen.main?.visibleFrame else { return }
        panel.setFrameOrigin(NSPoint(x: s.maxX - panel.frame.width - 16, y: s.minY + 16))
    }

    // Google の予定を読む。読めない時は、その理由を返す
    func fromCalendar() -> (plans: [Plan]?, why: String) {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess: break
        case .notDetermined: return (nil, "カレンダーの許可を待っています")
        default: return (nil, "カレンダーの許可がありません")
        }
        let google = store.calendars(for: .event).filter {
            let title = $0.source.title.lowercased()
            return title.contains("google") || title.contains("gmail")
        }
        if google.isEmpty { return (nil, "MacのカレンダーにGoogleがありません") }
        let now = Date()
        let range = store.predicateForEvents(withStart: now.addingTimeInterval(-60), end: now.addingTimeInterval(30 * 86400), calendars: google)
        let events = store.events(matching: range).filter { e in
            !e.isAllDay && e.status != .canceled
                && e.attendees?.first(where: \.isCurrentUser)?.participantStatus != .declined
        }
        return (events.map { Plan(name: $0.title ?? "（名前なし）", start: $0.startDate) }, "")
    }

    @objc func reload() {
        let (found, why) = fromCalendar()
        if let found {
            plans = found
            source = "Googleカレンダーから読んでいます"
        } else if let text = try? String(contentsOf: file, encoding: .utf8) {
            let r = parse(text, now: Date())
            plans = r.plans
            source = "yotei.txt から読んでいます（\(why)）"
            if !r.badLines.isEmpty { source += " 読めない行: " + r.badLines.map { "\($0)行目" }.joined(separator: "、") }
        } else {
            plans = []
            source = "yotei.txt も読めません（\(why)）"
        }
        // 状態だけを残す（予定の名前は書かない）
        try? (source + "\n").write(to: bundle.deletingLastPathComponent().appendingPathComponent("status.txt"), atomically: true, encoding: .utf8)
        refresh()
    }

    @objc func refresh() { show(now: Date()) }
    func show(now: Date) {
        var soon = false
        if let p = nextPlan(plans, now: now) {
            name.stringValue = p.name.split(whereSeparator: \.isNewline).joined(separator: " ")
            time.stringValue = "\(wait(p.start, now: now))（\(clockText(p.start, now: now))）"
            soon = p.start.timeIntervalSince(now) <= 10 * 60
        } else {
            name.stringValue = "次の予定はないよ"
            time.stringValue = "のんびりしよう"
        }
        paper.layer?.backgroundColor = (soon ? soonColor : paperColor).cgColor
        name.toolTip = name.stringValue
        paper.toolTip = source
    }
}

extension Yotei: NSMenuDelegate {
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        menu.addItem(withTitle: source, action: nil, keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "読み直す", action: #selector(reload), keyEquivalent: "").target = self
        menu.addItem(withTitle: "猫を休ませる", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
    }
}

let checking = CommandLine.arguments.contains("--check")
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let yotei = Yotei(checking: checking)
app.delegate = yotei

// 動作の確かめ: 作り物の予定だけを使い、本物のカレンダーには触らない
if checking {
    DispatchQueue.main.async {
        func expect(_ ok: Bool, _ what: String) {
            print(ok ? "○" : "×", what)
            if !ok { exit(1) }
        }
        let cal = Calendar(identifier: .gregorian)
        func at(_ d: Int, _ h: Int, _ m: Int) -> Date { cal.date(from: DateComponents(year: 2027, month: 1, day: d, hour: h, minute: m))! }
        func picture(_ file: String) {
            let rep = yotei.paper.bitmapImageRepForCachingDisplay(in: yotei.paper.bounds)!
            yotei.paper.cacheDisplay(in: yotei.paper.bounds, to: rep)
            try? rep.representation(using: .png, properties: [:])?.write(to: yotei.bundle.deletingLastPathComponent().appendingPathComponent(file))
        }
        let r = parse("# 説明\n2027-01-05 14:00 歯医者 駅前\n２０２７／１／５　１５：３０　お茶\n\n2027-02-30 10:00 ない日\nなにか\n9:00 朝の会\n", now: at(5, 12, 0))
        expect(r.plans.contains { $0.name == "歯医者 駅前" && $0.start == at(5, 14, 0) }, "日付と時刻と名前を読む")
        expect(r.plans.contains { $0.name == "お茶" && $0.start == at(5, 15, 30) }, "全角でも読む")
        expect(r.badLines == [5, 6], "読めない行が分かる")
        expect(nextPlan(r.plans, now: at(5, 12, 0))?.name == "歯医者 駅前", "いちばん近い予定を選ぶ")
        expect(nextPlan(r.plans, now: at(5, 14, 2))?.name == "お茶", "過ぎた予定は飛ばす")
        expect(nextPlan(r.plans, now: at(5, 20, 0))?.start == at(6, 9, 0), "時刻だけの予定は毎日")
        expect(wait(at(5, 14, 0), now: at(5, 13, 35)) == "あと25分", "あと何分かを出す")
        expect(wait(at(5, 14, 0), now: at(5, 12, 0)) == "あと2時間" && wait(at(7, 14, 0), now: at(5, 12, 0)) == "あと2日2時間", "長い時は時間と日で出す")
        expect(wait(at(5, 14, 0), now: at(5, 14, 0)) == "いま始まるよ", "始まった時")
        yotei.plans = r.plans
        yotei.show(now: at(5, 13, 35)); picture("far.png")
        yotei.plans = [Plan(name: "とても長い名前の打ち合わせと、そのあとの片づけ", start: at(5, 14, 0))]
        yotei.show(now: at(5, 13, 52)); picture("soon.png")
        yotei.plans = []
        yotei.show(now: at(5, 12, 0)); picture("none.png")
        exit(0)
    }
}
app.run()
