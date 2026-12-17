import AppKit
import SwiftUI

private let ink = Color(red: 0.22, green: 0.14, blue: 0.11)
private let accent = Color(red: 0.98, green: 0.47, blue: 0.25)
private let paper = Color(red: 1, green: 0.98, blue: 0.94)
private let green = Color(red: 0.18, green: 0.48, blue: 0.33)

private func image(_ key: String) -> NSImage {
  let path = Bundle.main.resourceURL!.appendingPathComponent("mascot-claude" + key)
  return NSImage(contentsOf: path)!
}
private let idle = image(".png")
private let working = image("-work.webp")
private let done = image("-done.webp")

final class Coach: ObservableObject {
  let prefs = UserDefaults.standard
  let bank: [String: [[String]]]
  @Published var cycle: Cycle {
    didSet {
      if let bytes = try? JSONEncoder().encode(cycle) { prefs.set(bytes, forKey: "cycle") }
    }
  }
  @Published var now = Date()
  @Published var line = "今天也要好好训练哦！"
  @Published var lash = false
  @Published var tiny = false {
    didSet {
      prefs.set(tiny, forKey: "tiny")
      layout?()
    }
  }
  @Published var sound = true { didSet { prefs.set(sound, forKey: "sound") } }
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
    cycle =
      (prefs.data(forKey: "cycle").flatMap { try? JSONDecoder().decode(Cycle.self, from: $0) })
      ?? Cycle()
    tiny = prefs.bool(forKey: "tiny")
    sound = prefs.object(forKey: "sound") as? Bool ?? true
    checks = prefs.bool(forKey: "checks")
    effects = prefs.object(forKey: "effects") as? Bool ?? true
    whipAudio = NSSound(
      contentsOf: Bundle.main.resourceURL!.appendingPathComponent("snap.wav"), byReference: false)
    resetCheck()
  }
  var color: Color { cycle.stage.isBreak ? green : ink }
  var portrait: NSImage {
    if cycle.stage.isBreak { return done }
    return cycle.stage == .focus && !cycle.paused ? working : idle
  }
  var time: String {
    let seconds = cycle.remaining(now)
    return String(format: "%02d:%02d", seconds / 60, seconds % 60)
  }
  var action: String {
    if checking { return "我在专注" }
    return cycle.stage == .ready ? "开始专注" : cycle.paused ? "继续" : "暂停"
  }
  var symbol: String { checking ? "checkmark" : cycle.end == nil ? "play.fill" : "pause.fill" }
  var caption: String { checking ? "在吗？" : cycle.paused ? "已暂停" : cycle.stage.rawValue }
  func toggle() {
    let date = Date()
    let stage = cycle.stage
    tick(date)
    guard stage == cycle.stage else { return }
    if checking {
      resetCheck()
      line = "收到，继续吧！"
      update?()
      return
    }
    cycle.toggle(at: date)
    resetCheck()
    line = cycle.paused ? "放心休息，计时已暂停。" : cycle.stage.isBreak ? "放松一下眼睛吧。" : "本小姐会盯着你的。"
    schedule()
  }
  func finish() {
    let stage = cycle.stage
    tick(Date())
    guard stage == cycle.stage else { return }
    let wasRest = cycle.stage.isBreak
    cycle.finishEarly(at: now)
    resetCheck()
    line = wasRest ? "休息结束，准备好再开始。" : "这次的时间记下啦。"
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
      cycle.advance(to: date)
      resetCheck()
      line = cycle.stage.isBreak ? "收获一个番茄！起来走走吧。" : "休息结束，下一轮等你开。"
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
        line = "抽查！30 秒内点一下对勾。"
        if sound { NSSound(named: "Tink")?.play() }
      }
    }
    update?()
  }
  func crack() {
    guard !cycle.paused && !cycle.stage.isBreak else { return }
    line = effects ? "啪！本小姐的鞭子可没下班。" : "先做最简单的一步吧。"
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
        }.stroke(ink, style: StrokeStyle(lineWidth: 3, lineCap: .round))
          .rotationEffect(.degrees(swing ? 22 : -83))
          .animation(.easeOut(duration: 0.29), value: swing)
      }
      Text("啪！").font(.system(size: 24, weight: .black)).italic().foregroundColor(.white)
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
  var coach: Coach
  func makeNSView(context: Context) -> DragSurface {
    let v = DragSurface()
    v.coach = coach
    v.setAccessibilityElement(true)
    v.setAccessibilityRole(.button)
    v.setAccessibilityLabel("打开训练面板")
    return v
  }
  func updateNSView(_ v: DragSurface, context: Context) {}
}
struct Mini: View {
  @ObservedObject var c: Coach
  var body: some View {
    VStack(spacing: -6) {
      if !c.tiny {
        ZStack {
          Image(nsImage: c.portrait).resizable().scaledToFit().shadow(
            color: .black.opacity(0.18), radius: 2, y: 2)
          if c.lash { Whip() }
          if c.checking || c.cycle.stage.isBreak {
            Text(c.checking ? "在吗？" : "休息中").font(.system(size: 11, weight: .bold))
              .padding(.horizontal, 7).padding(.vertical, 3).background(paper, in: Capsule())
              .foregroundColor(c.color).offset(x: 31, y: -41).rotationEffect(.degrees(7))
          }
          DragArea(coach: c)
        }.frame(width: 125, height: 126).help("拖动大小姐移动 · 单击展开 · 右键设置")
      }
      HStack(spacing: 4) {
        HStack(spacing: 4) {
          if c.cycle.stage.isBreak {
            Image(systemName: "cup.and.saucer.fill").font(.system(size: 11))
          } else {
            Tomato(size: 13)
          }
          Text(c.lash && c.tiny ? "啪！" : c.checking ? "在吗？" : c.time)
            .font(.system(size: 15, weight: .bold, design: .rounded)).monospacedDigit()
            .minimumScaleFactor(0.82)
        }.foregroundColor(c.color).frame(width: 78, height: 28).overlay(DragArea(coach: c))
          .help(c.caption + " · 点击展开")
        Button(action: c.toggle) {
          Image(systemName: c.symbol).font(.system(size: 10, weight: .bold))
            .frame(width: 24, height: 24).foregroundColor(.white)
            .background(c.cycle.stage.isBreak ? green : accent, in: Circle())
        }.buttonStyle(.plain).help(c.action).accessibilityLabel(c.action)
      }.padding(.leading, 5).padding(.trailing, 4).padding(.vertical, 3)
        .background(paper, in: Capsule()).overlay(Capsule().strokeBorder(ink, lineWidth: 1.5))
        .shadow(color: .black.opacity(0.17), radius: 2, y: 2)
    }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom).padding(.bottom, 5)
  }
}

struct Tomato: View {
  var size: CGFloat
  var body: some View {
    ZStack {
      Ellipse().fill(Color(red: 0.94, green: 0.32, blue: 0.19)).frame(
        width: size, height: size * 0.86
      ).offset(y: size * 0.08)
      Image(systemName: "leaf.fill").font(.system(size: size * 0.64)).foregroundColor(green).offset(
        y: -size * 0.33)
    }.frame(width: size, height: size)
  }
}

struct Pill: ButtonStyle {
  var primary = false
  func makeBody(configuration: Configuration) -> some View {
    configuration.label.font(.system(size: 13, weight: .semibold))
      .frame(maxWidth: .infinity, minHeight: 34)
      .background(primary ? accent : Color.white, in: RoundedRectangle(cornerRadius: 11))
      .overlay(
        RoundedRectangle(cornerRadius: 11).strokeBorder(
          primary ? ink : ink.opacity(0.18), lineWidth: 1.2)
      )
      .opacity(configuration.isPressed ? 0.6 : 1)
  }
}

struct Detail: View {
  @ObservedObject var c: Coach
  @State private var confirmStop = false
  let titles = ["番茄钟", "练习", "记录", "设置"]
  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        Tomato(size: 18)
        Text("HumanTrainer").font(.system(size: 16, weight: .heavy, design: .rounded))
        Spacer()
        Button {
          c.sound.toggle()
        } label: {
          Image(systemName: c.sound ? "speaker.wave.2.fill" : "speaker.slash.fill")
        }.help("音效")
        Button {
          c.close?()
        } label: {
          Image(systemName: "xmark").frame(width: 22, height: 22)
        }.help("收起")
      }.buttonStyle(.plain)
      HStack(spacing: 3) {
        ForEach(0..<4, id: \.self) { i in
          Button(titles[i]) {
            c.tab = i
            confirmStop = false
          }
          .buttonStyle(.plain).font(.system(size: 13, weight: .semibold))
          .frame(maxWidth: .infinity, minHeight: 28)
          .background(c.tab == i ? Color.white : .clear, in: RoundedRectangle(cornerRadius: 8))
          .contentShape(Rectangle()).onTapGesture {
            c.tab = i
            confirmStop = false
          }
        }
      }.padding(3).background(ink.opacity(0.065), in: RoundedRectangle(cornerRadius: 11))
      switch c.tab {
      case 0: focus
      case 1: ScrollView { practice }.frame(height: 270)
      case 2: history
      default: settings
      }
    }.frame(width: 276).padding(16).background(paper).foregroundColor(ink)
      .environment(\.colorScheme, .light).tint(accent)
  }
  var focus: some View {
    VStack(spacing: 10) {
      if c.cycle.stage == .ready {
        TextField(
          "这一轮想做什么？",
          text: Binding(get: { c.cycle.target }, set: { c.cycle.target = String($0.prefix(90)) })
        )
        .textFieldStyle(.plain).padding(10).background(
          .white, in: RoundedRectangle(cornerRadius: 9)
        )
        .onSubmit {
          c.toggle()
          c.close?()
        }
      } else {
        Text(c.cycle.label).font(.headline).lineLimit(1).padding(.vertical, 4)
      }
      HStack {
        Text(c.caption).foregroundColor(c.color).font(.system(size: 12, weight: .semibold))
        Spacer()
        ForEach(0..<4, id: \.self) { i in
          Tomato(size: 14).opacity(
            i < ((c.cycle.rounds == 4 && c.cycle.stage == .focus) ? 0 : c.cycle.rounds) ? 1 : 0.2)
        }
      }
      Text(c.time).font(.system(size: 50, weight: .bold, design: .rounded)).monospacedDigit()
        .foregroundColor(c.color)
      if c.cycle.stage == .ready {
        HStack {
          ForEach([15, 25, 45], id: \.self) { mins in
            Button("\(mins) 分钟") { c.cycle.focus = mins }.buttonStyle(
              Pill(primary: c.cycle.focus == mins))
          }
        }
      }
      Text(c.checking ? "30 秒内点一下对勾。" : c.line).font(.system(size: 12)).foregroundColor(
        ink.opacity(0.78))
      if confirmStop && c.cycle.stage == .focus {
        Text("保留专注时间，本轮不计番茄。").font(.caption)
        HStack {
          Button("继续训练") { confirmStop = false }
          Button("确认结束") {
            confirmStop = false
            c.finish()
          }
        }.buttonStyle(Pill())
      } else {
        HStack {
          Button {
            c.toggle()
            c.close?()
          } label: {
            Label(c.action, systemImage: c.symbol)
          }.buttonStyle(Pill(primary: true))
          if c.cycle.stage.isBreak {
            Button("跳过休息") { c.finish() }.buttonStyle(Pill())
          } else if c.cycle.stage == .focus {
            Button("提前结束") { confirmStop = true }.buttonStyle(Pill())
          }
        }
        if !c.cycle.paused && !c.cycle.stage.isBreak {
          Button {
            c.crack()
          } label: {
            Label("我要摸鱼", systemImage: "cup.and.saucer")
          }.buttonStyle(.plain).font(.caption)
        }
      }
    }.onChange(of: c.cycle.stage) { _ in confirmStop = false }
  }
  var practice: some View {
    VStack(alignment: .leading, spacing: 10) {
      Picker("科目", selection: $c.topic) {
        ForEach(c.bank.keys.sorted(), id: \.self) { Text($0).tag($0) }
      }.onChange(of: c.topic) { _ in c.next() }
      if let q = c.quiz {
        Text(q.prompt).fixedSize(horizontal: false, vertical: true).font(
          .system(size: 13, weight: .medium))
        ForEach(q.choices, id: \.self) { choice in
          Button {
            c.grade(choice)
          } label: {
            HStack {
              Text(choice).fixedSize(horizontal: false, vertical: true)
              Spacer()
              if c.selected != nil {
                if choice == q.answer {
                  Image(systemName: "checkmark.circle.fill").foregroundColor(green)
                } else if choice == c.selected {
                  Image(systemName: "xmark.circle.fill").foregroundColor(.red)
                }
              }
            }.padding(9).background(.white, in: RoundedRectangle(cornerRadius: 10))
          }.buttonStyle(.plain)
        }
        if let selected = c.selected {
          Text((selected == q.answer ? "答对啦！" : "再想一步。") + q.reason).fixedSize(
            horizontal: false, vertical: true
          ).font(.callout)
          Button(selected == q.answer ? "下一题" : "重练这题") { c.next() }.buttonStyle(
            Pill(primary: true))
        }
      }
    }.onAppear { if c.quiz == nil { c.next() } }
  }
  var history: some View {
    let today = c.cycle.log.filter { Calendar.current.isDateInToday($0.at) }
    let count = today.filter(\.tomato).count
    let minutes = today.reduce(0) { $0 + $1.seconds } / 60
    return VStack(alignment: .leading, spacing: 9) {
      Text("今天收获 \(count) 个番茄，专注 \(minutes) 分钟").font(.headline)
      if c.cycle.log.isEmpty {
        Text("第一轮结束后，记录会出现在这里。").font(.caption)
      } else {
        ScrollView {
          LazyVStack(alignment: .leading, spacing: 8) {
            ForEach(Array(c.cycle.log.indices.reversed()), id: \.self) { i in
              let r = c.cycle.log[i]
              VStack(alignment: .leading, spacing: 3) {
                HStack {
                  Text(r.title).lineLimit(1)
                  Spacer()
                  if r.tomato { Tomato(size: 13) }
                  Text(
                    r.question != nil
                      ? (r.passed ? "答对" : "待重练") : "\(r.seconds/60) 分 \(r.seconds%60) 秒"
                  ).font(.caption)
                }
                if let q = r.question { Text(q).font(.caption).lineLimit(3) }
                Text(r.at.formatted(date: .numeric, time: .shortened)).font(.caption)
                  .foregroundColor(.secondary)
              }.padding(9).background(.white, in: RoundedRectangle(cornerRadius: 10))
            }
          }
        }.frame(height: 205)
      }
    }
  }
  var settings: some View {
    VStack(alignment: .leading, spacing: 7) {
      Stepper("专注　\(c.cycle.focus) 分钟", value: $c.cycle.focus, in: 1...180)
      Stepper("短休　\(c.cycle.short) 分钟", value: $c.cycle.short, in: 1...60)
      Stepper("长休　\(c.cycle.long) 分钟", value: $c.cycle.long, in: 1...90)
      Text("时长从下个阶段生效，每 4 轮长休一次。").font(.caption).foregroundColor(.secondary)
      Divider()
      Toggle("仅显示计时条", isOn: $c.tiny)
      Toggle("每 5 分钟抽查一次", isOn: $c.checks)
      Toggle("挥鞭特效", isOn: $c.effects)
      Toggle("提示音", isOn: $c.sound)
      Text("原设 ZipZipPipe · D-one MAX 非商用改绘").font(.caption).foregroundColor(
        .secondary)
      Button("退出 HumanTrainer") { NSApp.terminate(nil) }.buttonStyle(Pill())
    }
  }
}

final class PetPanel: NSPanel {
  override var canBecomeKey: Bool { false }
  override var canBecomeMain: Bool { false }
}
@main final class App: NSObject, NSApplicationDelegate {
  let c = Coach()
  let pop = NSPopover()
  var window: PetPanel!
  var status: NSStatusItem!
  var mini: NSHostingView<Mini>!
  var hidden = false
  static func main() {
    let app = NSApplication.shared
    let delegate = App()
    app.setActivationPolicy(.accessory)
    app.delegate = delegate
    withExtendedLifetime(delegate) { app.run() }
  }
  func applicationDidFinishLaunching(_ note: Notification) {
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
    status.button?.toolTip = "HumanTrainer · 显示训练、隐藏或退出"
    pop.behavior = .transient
    pop.animates = false
    pop.appearance = NSAppearance(named: .aqua)
    c.layout = { [weak self] in self?.reposition() }
    c.update = { [weak self] in self?.updateMenu() }
    c.move = { [weak self] p in self?.place(p) }
    c.panel = { [weak self] in self?.togglePanel() }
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
    c.tick(Date())
    c.resetCheck()
  }
  @objc func reposition() {
    let bounds = (NSScreen.main ?? NSScreen.screens[0]).visibleFrame
    let p =
      c.prefs.string(forKey: "origin").map { NSPointFromString($0) }
      ?? NSPoint(x: bounds.maxX - 157, y: bounds.minY + 28)
    place(p)
  }
  func place(_ p: NSPoint) {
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
      (c.action, #selector(toggleTime)), (c.tiny ? "显示大小姐" : "仅显示计时条", #selector(compact)),
      (hidden ? "显示桌宠" : "隐藏桌宠", #selector(visibility)), ("退出 HumanTrainer", #selector(quit)),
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
