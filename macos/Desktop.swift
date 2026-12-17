import AppKit
import SwiftUI

let baseColor = Color(red: 0.048, green: 0.074, blue: 0.115)
let surface = Color(red: 0.09, green: 0.134, blue: 0.19)
let bright = Color(red: 0.9, green: 0.95, blue: 1)
let muted = Color(red: 0.62, green: 0.70, blue: 0.79)
let accent = Color(red: 0.24, green: 0.91, blue: 0.94)
let green = Color(red: 0.45, green: 0.96, blue: 0.68)
let amber = Color(red: 1, green: 0.65, blue: 0.38)

private func image(_ key: String) -> NSImage {
  let path = Bundle.main.resourceURL!.appendingPathComponent("mascot-claude" + key)
  return NSImage(contentsOf: path)!
}
private let idle = image(".png")
private let working = image("-work.webp")
private let done = image("-done.webp")

final class Coach: ObservableObject {
  let prefs = UserDefaults.standard
  let talk = Companion()
  var fileDialog: ((Bool) -> Void)?
  let bank: [String: [[String]]]
  @Published var cycle: Cycle {
    didSet {
      if let bytes = try? JSONEncoder().encode(cycle) { prefs.set(bytes, forKey: "cycle") }
    }
  }
  @Published var now = Date()
  let glossary: Glossary
  @Published var message = Message.ready
  @Published var en = false {
    didSet {
      prefs.set(en, forKey: "english")
      talk.stopAutomatic()
      update?()
    }
  }
  func tr(_ zh: String, _ english: String) -> String { en ? english : zh }
  func subject(_ key: String) -> String {
    guard en else { return key }
    return ["逻辑推理": "Logic", "物理直觉": "Physics", "概率与估算": "Probability & estimation"][key] ?? key
  }
  func text(_ value: String, _ prompt: String) -> String {
    en ? glossary.translate(value, for: prompt) : value
  }
  func goal(_ title: String) -> String {
    title == "自由专注" ? tr(title, "Open focus") : title
  }
  var progress: Double {
    guard cycle.stage != .ready && cycle.duration > 0 else { return 0 }
    return 1 - Double(cycle.remaining(now)) / Double(cycle.duration)
  }
  var round: Int { cycle.stage.isBreak ? cycle.rounds : cycle.rounds % 4 + 1 }
  var line: String { message.text(en) }
  @Published var lash = false
  @Published var tiny = false {
    didSet {
      prefs.set(tiny, forKey: "tiny")
      if tiny { talk.stopAutomatic() }
      layout?()
    }
  }
  @Published var sound = true {
    didSet {
      prefs.set(sound, forKey: "sound")
      if !sound { talk.stopVoice() }
    }
  }
  @Published var checks = false {
    didSet {
      prefs.set(checks, forKey: "checks")
      resetCheck()
    }
  }
  @Published var effects = true { didSet { prefs.set(effects, forKey: "effects") } }
  @Published var tab = 0
  @Published var topic = "逻辑推理"
  @Published var quiz: Exercise?
  @Published var selected: String?
  @Published var checking = false
  var checkAt = Date.distantFuture
  var timer: Timer?
  var layout: (() -> Void)?
  var update: (() -> Void)?
  var panel: (() -> Void)?
  var move: ((NSPoint) -> Void)?
  var close: (() -> Void)?
  var whipAudio: NSSound?
  var lashTask: DispatchWorkItem?

  init() {
    let path = Bundle.main.resourceURL!.appendingPathComponent("questions.json")
    bank = try! JSONDecoder().decode([String: [[String]]].self, from: Data(contentsOf: path))
    let enURL = Bundle.main.resourceURL!.appendingPathComponent("questions.en.json")
    let english = try! JSONDecoder().decode(Glossary.Bank.self, from: Data(contentsOf: enURL))
    glossary = Glossary(source: bank, english: english)
    cycle =
      (prefs.data(forKey: "cycle").flatMap { try? JSONDecoder().decode(Cycle.self, from: $0) })
      ?? Cycle()
    en = prefs.bool(forKey: "english")
    message =
      cycle.paused ? .paused : cycle.stage == .focus ? .focus : cycle.stage.isBreak ? .rest : .ready
    tiny = prefs.bool(forKey: "tiny")
    sound = prefs.object(forKey: "sound") as? Bool ?? true
    checks = prefs.bool(forKey: "checks")
    effects = prefs.object(forKey: "effects") as? Bool ?? true
    whipAudio = NSSound(
      contentsOf: Bundle.main.resourceURL!.appendingPathComponent("snap.wav"), byReference: false)
    resetCheck()
  }
  var color: Color { checking || cycle.paused ? amber : cycle.stage.isBreak ? green : accent }
  var portrait: NSImage {
    if cycle.stage.isBreak { return done }
    return cycle.stage == .focus && !cycle.paused ? working : idle
  }
  var time: String {
    let seconds = cycle.remaining(now)
    return String(format: "%02d:%02d", seconds / 60, seconds % 60)
  }
  var action: String {
    if checking { return tr("我在专注", "Check in") }
    return cycle.stage == .ready
      ? tr("开始训练", "Start session") : cycle.paused ? tr("继续", "Resume") : tr("暂停", "Pause")
  }
  var symbol: String { checking ? "checkmark" : cycle.end == nil ? "play.fill" : "pause.fill" }
  var caption: String {
    if checking { return tr("在吗？", "Check in") }
    if cycle.paused { return tr("已暂停", "Paused") }
    switch cycle.stage {
    case .ready: return tr("准备就绪", "Ready")
    case .focus: return tr("专注中", "Focusing")
    case .rest: return tr("短休息", "Short break")
    case .longRest: return tr("长休息", "Long break")
    }
  }
  func toggle() {
    let date = Date()
    let stage = cycle.stage
    tick(date)
    guard stage == cycle.stage else { return }
    if checking {
      resetCheck()
      message = .acknowledged
      update?()
      return
    }
    cycle.toggle(at: date)
    talk.stopAutomatic()
    resetCheck()
    message = cycle.paused ? .paused : cycle.stage.isBreak ? .rest : .focus
    if !cycle.paused && cycle.stage == .focus { talk.event(self) }
    schedule()
  }
  func finish() {
    let stage = cycle.stage
    tick(Date())
    guard stage == cycle.stage else { return }
    let wasRest = cycle.stage.isBreak
    talk.stopAutomatic()
    cycle.finishEarly(at: now)
    resetCheck()
    message = wasRest ? .expired : .finished
    schedule()
  }
  func schedule() {
    timer?.invalidate()
    timer = nil
    if cycle.end != nil {
      let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.tick(Date()) }
      t.tolerance = 0.08
      RunLoop.main.add(t, forMode: .common)
      timer = t
    }
    update?()
  }
  func resetCheck() {
    checking = false
    checkAt = Date().addingTimeInterval(300)
  }
  func tick(_ date: Date) {
    now = date
    // Do not mutate the persisted model on every tick.
    if let end = cycle.end, date >= end {
      talk.stopAutomatic()
      cycle.advance(to: date)
      resetCheck()
      message = cycle.stage.isBreak ? .done : .expired
      if sound { NSSound(named: "Glass")?.play() }
      schedule()
      return
    }
    if checks && cycle.stage == .focus && !cycle.paused && date >= checkAt {
      if checking {
        resetCheck()
        crack()
      } else if cycle.remaining(now) > 30 {
        checking = true
        checkAt = date.addingTimeInterval(30)
        message = .check
        if sound { NSSound(named: "Tink")?.play() }
      }
    }
    talk.periodic(self, at: date)
    update?()
  }
  func crack() {
    guard !cycle.paused && !cycle.stage.isBreak else { return }
    message = effects ? .snap : .hint
    talk.event(self)
    guard effects else { return }
    if sound {
      whipAudio?.stop()
      whipAudio?.play()
    }
    lashTask?.cancel()
    lash = true
    let work = DispatchWorkItem { [weak self] in self?.lash = false }
    lashTask = work
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.72, execute: work)
  }
  func next() {
    quiz = Exercise.next(topic: topic, bank: bank[topic] ?? [], log: cycle.log)
    selected = nil
  }
  func grade(_ answer: String) {
    guard let q = quiz, selected == nil else { return }
    selected = answer
    cycle.log.append(
      Record(at: Date(), title: q.topic, question: q.prompt, passed: answer == q.answer))
  }
}

struct Whip: View {
  var en: Bool
  @State var swing = false
  @Environment(\.accessibilityReduceMotion) var reduced
  var body: some View {
    ZStack {
      if !reduced {
        Path { p in
          p.move(to: CGPoint(x: 53, y: 74))
          p.addCurve(
            to: CGPoint(x: 107, y: 48), control1: CGPoint(x: 140, y: 8),
            control2: CGPoint(x: 70, y: 0))
          p.addQuadCurve(to: CGPoint(x: 79, y: 114), control: CGPoint(x: 140, y: 100))
        }.stroke(baseColor, style: StrokeStyle(lineWidth: 3, lineCap: .round))
          .rotationEffect(.degrees(swing ? 22 : -83))
          .animation(.easeOut(duration: 0.29), value: swing)
      }
      Text(en ? "Snap!" : "啪！").font(.system(size: 19, weight: .black)).italic().foregroundColor(
        baseColor
      )
      .padding(5).background(accent, in: Capsule()).rotationEffect(.degrees(-12)).offset(
        x: 29, y: 15)
    }.onAppear { swing = true }.allowsHitTesting(false)
  }
}

// Use screen coordinates, so moving the panel cannot feed back into drag distance.
final class DragSurface: NSView {
  var coach: Coach!
  var origin = NSPoint.zero, pointer = NSPoint.zero
  var dragged = false
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func mouseDown(with event: NSEvent) {
    origin = window?.frame.origin ?? .zero
    pointer = NSEvent.mouseLocation
    dragged = false
  }
  override func mouseDragged(with event: NSEvent) {
    let p = NSEvent.mouseLocation
    let dx = p.x - pointer.x
    let dy = p.y - pointer.y
    if dragged || hypot(dx, dy) > 3 {
      dragged = true
      coach.move?(NSPoint(x: origin.x + dx, y: origin.y + dy))
    }
  }
  override func mouseUp(with event: NSEvent) { if !dragged { coach.panel?() } }
  override func rightMouseDown(with event: NSEvent) {
    coach.tab = 3
    coach.panel?()
  }
  override func accessibilityPerformPress() -> Bool {
    coach.panel?()
    return true
  }
}
struct DragArea: NSViewRepresentable {
  @ObservedObject var coach: Coach
  func makeNSView(context: Context) -> DragSurface {
    let v = DragSurface()
    v.coach = coach
    v.setAccessibilityElement(true)
    v.setAccessibilityRole(.button)

    return v
  }
  func updateNSView(_ v: DragSurface, context: Context) {
    v.setAccessibilityLabel(coach.tr("打开训练面板", "Open training panel"))
  }
}
final class PetPanel: NSPanel {
  override var canBecomeKey: Bool { false }
  override var canBecomeMain: Bool { false }
}
@main final class App: NSObject, NSApplicationDelegate {
  let c = Coach()
  let pop = NSPopover()
  let bubble = Bubble()
  var window: PetPanel!
  var status: NSStatusItem!
  var mini: NSHostingView<Mini>!
  var hidden = false {
    didSet {
      c.talk.visible = !hidden
      if hidden { c.talk.stopAutomatic() }
    }
  }
  static func main() {
    let app = NSApplication.shared
    let delegate = App()
    app.setActivationPolicy(.accessory)
    app.delegate = delegate
    withExtendedLifetime(delegate) { app.run() }
  }
  // A menu-bar app has no default Edit menu to route keyboard shortcuts to field editors.
  private func installTextCommands() {
    let menu = NSMenu()
    let edit = NSMenu(title: c.tr("编辑", "Edit"))
    menu.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = NSMenu(title: "HumanTrainer")
    menu.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = edit
    for (title, action, key) in [
      (c.tr("撤销", "Undo"), "undo:", "z"), (c.tr("重做", "Redo"), "redo:", "Z"),
      (c.tr("剪切", "Cut"), "cut:", "x"), (c.tr("复制", "Copy"), "copy:", "c"),
      (c.tr("粘贴", "Paste"), "paste:", "v"), (c.tr("全选", "Select All"), "selectAll:", "a"),
    ] {
      edit.addItem(withTitle: title, action: Selector(action), keyEquivalent: key)
    }
    NSApp.mainMenu = menu
  }
  func applicationDidFinishLaunching(_ note: Notification) {
    installTextCommands()
    window = PetPanel(
      contentRect: NSRect(x: 0, y: 0, width: 132, height: 166),
      styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    window.title = "HumanTrainer"
    window.isOpaque = false
    window.backgroundColor = .clear
    window.hasShadow = false
    window.level = .floating
    window.hidesOnDeactivate = false
    window.isReleasedWhenClosed = false
    window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
    mini = NSHostingView(rootView: Mini(c: c))
    mini.sizingOptions = []
    window.contentView = mini
    status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    status.button?.target = self
    status.button?.action = #selector(menu)

    pop.behavior = .transient
    pop.animates = false
    pop.appearance = NSAppearance(named: .darkAqua)
    c.layout = { [weak self] in self?.reposition() }
    c.update = { [weak self] in self?.updateMenu() }
    c.move = { [weak self] p in self?.place(p) }
    c.panel = { [weak self] in self?.togglePanel() }
    c.talk.show = { [weak self] text in
      guard let self else { return }
      self.bubble.present(text, beside: self.window)
    }
    c.fileDialog = { [weak self] opening in
      self?.pop.behavior = opening ? .applicationDefined : .transient
    }
    c.close = { [weak self] in self?.pop.performClose(nil) }
    reposition()
    window.orderFrontRegardless()
    c.tick(Date())
    c.schedule()
    NSWorkspace.shared.notificationCenter.addObserver(
      self, selector: #selector(wake), name: NSWorkspace.didWakeNotification, object: nil)
    NotificationCenter.default.addObserver(
      self, selector: #selector(reposition),
      name: NSApplication.didChangeScreenParametersNotification, object: nil)
  }
  @objc func wake() {
    c.resetCheck()
    c.tick(Date())
  }
  @objc func reposition() {
    let bounds = (NSScreen.main ?? NSScreen.screens[0]).visibleFrame
    let p =
      c.prefs.string(forKey: "origin").map { NSPointFromString($0) }
      ?? NSPoint(x: bounds.maxX - 157, y: bounds.minY + 28)
    place(p)
  }
  func place(_ p: NSPoint) {
    if bubble.panel.isVisible { bubble.hide() }
    let height: CGFloat = c.tiny ? 42 : 166
    let center = NSPoint(x: p.x + 66, y: p.y + height / 2)
    let screen =
      NSScreen.screens.first { $0.frame.contains(center) } ?? NSScreen.main ?? NSScreen.screens[0]
    let bounds = screen.visibleFrame
    let origin = NSPoint(
      x: min(bounds.maxX - 132, max(bounds.minX, p.x)),
      y: min(bounds.maxY - height, max(bounds.minY, p.y)))
    window.setFrame(NSRect(origin: origin, size: NSSize(width: 132, height: height)), display: true)
    c.prefs.set(NSStringFromPoint(origin), forKey: "origin")
  }
  func togglePanel() {
    if pop.isShown {
      pop.performClose(nil)
      return
    }
    hidden = false
    window.orderFrontRegardless()
    pop.contentViewController = NSHostingController(rootView: Detail(c: c))
    let bounds = window.screen?.visibleFrame ?? NSScreen.screens[0].visibleFrame
    let anchor: NSRectEdge = window.frame.midY < bounds.midY ? .maxY : .minY
    NSApp.activate(ignoringOtherApps: true)
    pop.show(
      relativeTo: mini.bounds, of: mini, preferredEdge: anchor)
  }
  func updateMenu() {
    status.button?.toolTip = c.tr("HumanTrainer · 显示训练、隐藏或退出", "HumanTrainer · Show, hide or quit")
    let icon =
      c.checking
      ? "exclamationmark.circle.fill" : c.cycle.stage.isBreak ? "cup.and.saucer" : "timer"
    status.button?.image = NSImage(systemSymbolName: icon, accessibilityDescription: "HumanTrainer")
    status.button?.title =
      c.cycle.stage == .ready ? "" : " " + (c.cycle.paused ? "Ⅱ " : "") + c.time
    status.button?.imagePosition = .imageLeading
  }
  @objc func menu() {
    let m = NSMenu()
    let entries: [(String, Selector)] = [
      ("HumanTrainer · " + c.caption, #selector(show)),
      (c.action, #selector(toggleTime)), (c.en ? "简体中文" : "English", #selector(language)),
      (c.tiny ? c.tr("显示大小姐", "Show Claude") : c.tr("仅显示计时条", "Timer only"), #selector(compact)),
      (
        hidden ? c.tr("显示桌宠", "Show companion") : c.tr("隐藏桌宠", "Hide companion"),
        #selector(visibility)
      ), (c.tr("退出 HumanTrainer", "Quit HumanTrainer"), #selector(quit)),
    ]
    for (title, action) in entries {
      let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
      item.target = self
      m.addItem(item)
    }
    status.menu = m
    status.button?.performClick(nil)
    status.menu = nil
  }
  @objc func show() {
    c.tab = 0
    if !pop.isShown { togglePanel() }
  }
  @objc func language() { c.en.toggle() }
  @objc func toggleTime() { c.toggle() }
  @objc func compact() { c.tiny.toggle() }
  @objc func visibility() {
    pop.performClose(nil)
    hidden.toggle()
    if hidden { window.orderOut(nil) } else { window.orderFrontRegardless() }
  }
  @objc func quit() { NSApp.terminate(nil) }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    hidden = false
    window.orderFrontRegardless()
    return true
  }
}
