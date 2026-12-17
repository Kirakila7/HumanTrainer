import AVFoundation
import SwiftUI

final class Companion: ObservableObject {
  private let prefs = UserDefaults.standard
  let file = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    .appendingPathComponent("HumanTrainer/library.json")
  @Published private(set) var library = LocalLibrary()
  @Published private(set) var api = ChatAPI()
  // Keep edits across transient popover closures. Only explicit saves affect live settings.
  @Published var libraryDraft = LocalLibrary()
  @Published var apiDraft = ChatAPI()
  @Published var pane = 0
  @Published var editingNotes = false
  @Published var reply = ""
  @Published var source = ""
  @Published var input = ""
  @Published var notice = ""
  @Published var busy = false
  @Published var bubbles = true {
    didSet {
      prefs.set(bubbles, forKey: "speech.bubbles")
      if !bubbles { show?(nil) }
    }
  }
  @Published var voice = false {
    didSet {
      prefs.set(voice, forKey: "speech.voice")
      if !voice { stopVoice() }
    }
  }
  @Published var interval = 10 {
    didSet {
      prefs.set(interval, forKey: "speech.delay")
      if interval == 0 { stopAutomatic() }
    }
  }
  var gate = TalkGate()
  var show: ((String?) -> Void)?
  var visible = true
  var incoming: Task<Void, Never>?
  private var generation = UUID()
  private var isAuto = false
  private var synthesizer: AVSpeechSynthesizer?
  private var previous = ""
  private var lastRequest = Date.distantPast
  init() {
    if let raw = prefs.data(forKey: "speech.api"),
      let saved = try? JSONDecoder().decode(ChatAPI.self, from: raw)
    {
      api = saved
    }
    if let raw = try? Data(contentsOf: file) {
      if let stored = try? JSONDecoder().decode(LocalLibrary.self, from: raw) {
        library = stored
      } else {
        notice = "资料读取失败 / Library unreadable"
      }
    }
    libraryDraft = library
    apiDraft = api
    interval = prefs.object(forKey: "speech.delay") as? Int ?? 10
    bubbles = prefs.object(forKey: "speech.bubbles") as? Bool ?? true
    voice = prefs.bool(forKey: "speech.voice")
    gate.last = prefs.object(forKey: "speech.last") as? Date
  }
  func stopVoice() { synthesizer?.stopSpeaking(at: .immediate) }
  func stopAutomatic() {
    if isAuto { cancel() }
    stopVoice()
    show?(nil)
  }
  func cancel() {
    generation = UUID()
    incoming?.cancel()
    incoming = nil
    busy = false
    isAuto = false
  }
  func setLibrary(_ new: LocalLibrary) throws {
    guard new.zh.utf8.count <= LocalLibrary.maxBytes, new.en.utf8.count <= LocalLibrary.maxBytes,
      new.notes.utf8.count <= LocalLibrary.maxBytes
    else { throw CocoaError(.fileWriteOutOfSpace) }
    try new.save(to: file)
    library = new
  }
  func configure(_ desired: ChatAPI, secret: String) throws {
    var config = desired
    config.endpoint = config.endpoint.trimmingCharacters(in: .whitespacesAndNewlines)
    config.model = config.model.trimmingCharacters(in: .whitespacesAndNewlines)
    let token = secret.trimmingCharacters(in: .whitespacesAndNewlines)
    if config.enabled || !token.isEmpty || !config.endpoint.isEmpty { _ = try config.checkedURL() }
    if !token.isEmpty && token.contains(where: \.isNewline) { throw ChatError.key }
    let changed = config.account != api.account
    config.hasKey = !token.isEmpty || (!changed && api.hasKey)
    if !config.enabled {
      config.automatic = false
      config.shareNotes = false
    }
    let encoded = try JSONEncoder().encode(config)
    if !token.isEmpty { try Vault.store(token, account: config.account) }
    if changed && api.hasKey { try Vault.remove(api.account) }
    cancel()
    api = config
    prefs.set(encoded, forKey: "speech.api")
  }
  func forget() throws {
    if api.hasKey { try Vault.remove(api.account) }
    cancel()
    api = ChatAPI()
    prefs.removeObject(forKey: "speech.api")
  }
  private func mark(_ date: Date) {
    gate.last = date
    prefs.set(date, forKey: "speech.last")
  }
  func periodic(_ c: Coach, at now: Date) {
    let active = c.cycle.stage == .focus && !c.cycle.paused && c.cycle.remaining(now) > 30
    let checking = c.checking || (c.checks && c.checkAt.timeIntervalSince(now) < 35)
    guard
      gate.due(
        at: now, interval: interval, focusing: active,
        visible: visible && !c.tiny && (bubbles || (voice && c.sound)), occupied: busy || checking)
    else { return }
    let phrase = library.phrase(en: c.en, avoiding: previous)
    previous = phrase
    mark(now)
    if api.enabled && api.automatic {
      request(
        c,
        text: c.tr(
          "给正在专注的我一句不打扰的简短鼓励。", "Give one brief, quiet word of encouragement during focus."),
        notes: [], fallback: phrase, automatic: true)
    } else {
      present(c, text: phrase, tag: c.tr("本地台词", "Local line"))
    }
  }
  func preview(_ c: Coach) {
    guard !busy else { return }
    let text = library.phrase(en: c.en, avoiding: previous)
    previous = text
    present(c, text: text, tag: c.tr("本地台词", "Local line"))
  }
  func event(_ c: Coach) {
    guard !busy, visible, !c.tiny, bubbles || (voice && c.sound), interval > 0,
      gate.due(at: Date(), interval: interval, focusing: true, visible: true, occupied: false)
    else { return }
    present(c, text: c.line, tag: c.tr("训练提示", "Training"))
  }
  func chat(_ c: Coach) {
    let question = input.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !question.isEmpty else { return }
    if isAuto { cancel() }
    guard !busy else { return }
    let userHits = LocalLibrary.search(question, in: LocalLibrary.lines(library.notes))
    let lessons = c.bank.keys.sorted().flatMap { topic in
      (c.bank[topic] ?? []).map { row in
        c.text(row[0], row[0]) + " " + c.text(row[1], row[0]) + " · " + c.text(row[4], row[0])
      }
    }
    let hits = userHits.isEmpty ? LocalLibrary.search(question, in: lessons) : userHits
    if api.enabled && Date().timeIntervalSince(lastRequest) < 3 {
      notice = c.tr("请稍等 3 秒再发送。", "Please wait 3 seconds before sending again.")
      return
    }
    input = ""
    notice = ""
    let fallback = hits.first ?? library.phrase(en: c.en, avoiding: previous)
    if api.enabled {
      request(c, text: question, notes: hits, fallback: fallback, automatic: false)
    } else {
      previous = fallback
      present(
        c, text: fallback,
        tag: hits.isEmpty
          ? c.tr("未命中 · 本地台词", "No match · Local line")
          : userHits.isEmpty ? c.tr("本地题库", "Exercises") : c.tr("本地知识库", "Local notes"))
    }
  }
  private func request(_ c: Coach, text: String, notes: [String], fallback: String, automatic: Bool)
  {
    let ticket = UUID()
    let config = api
    let english = c.en
    generation = ticket
    isAuto = automatic
    busy = true
    lastRequest = Date()
    incoming = Task { @MainActor [weak self, weak c] in
      guard let self, let c else { return }
      defer {
        if self.generation == ticket {
          self.busy = false
          self.isAuto = false
          self.incoming = nil
        }
      }
      do {
        try Task.checkCancellation()
        let token = config.hasKey ? try Vault.read(config.account) : ""
        let req = try config.request(text: text, en: english, notes: notes, token: token)
        try Task.checkCancellation()
        let result = try await config.send(req)
        guard self.generation == ticket else { return }
        let source =
          config.shareNotes && !notes.isEmpty
          ? c.tr("模型 + 参考资料", "Model + references") : c.tr("模型", "Model")
        self.present(c, text: result, tag: source)
      } catch {
        guard self.generation == ticket, !Task.isCancelled else { return }
        self.notice =
          (error as? ChatError)?.label(english)
          ?? c.tr("连接失败，请检查网络和接口。", "Connection failed. Check the endpoint.")
        if !automatic && self.input.isEmpty { self.input = text }
        self.present(c, text: fallback, tag: c.tr("接口失败 · 本地回复", "API unavailable · Local reply"))
      }
    }
  }
  private func present(_ c: Coach, text: String, tag: String) {
    mark(Date())
    reply = text
    source = tag
    guard visible else { return }
    if bubbles { show?(text) }
    if voice && c.sound {
      let engine = synthesizer ?? AVSpeechSynthesizer()
      synthesizer = engine
      engine.stopSpeaking(at: .immediate)
      let item = AVSpeechUtterance(string: String(text.prefix(180)))
      item.voice = AVSpeechSynthesisVoice(language: c.en ? "en-US" : "zh-CN")
      engine.speak(item)
    }
  }
}

struct BubbleView: View {
  let bodyText: String
  let onLeft: Bool
  var body: some View {
    HStack(spacing: 0) {
      if !onLeft { pointer.rotationEffect(.degrees(180)) }
      VStack(alignment: .leading, spacing: 5) {
        HStack(spacing: 5) {
          Image(systemName: "waveform").foregroundColor(amber)
          Text("CLAUDE").font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(1.1)
            .foregroundColor(accent)
        }
        Text(bodyText).font(.system(size: 13, weight: .medium)).foregroundColor(bright)
          .lineSpacing(2).lineLimit(4).fixedSize(horizontal: false, vertical: true)
      }.frame(width: 194, alignment: .leading).padding(12)
        .background(
          LinearGradient(
            colors: [surface, baseColor], startPoint: .topLeading, endPoint: .bottomTrailing),
          in: RoundedRectangle(cornerRadius: 14)
        )
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(accent.opacity(0.48)))
      if onLeft { pointer }
    }.shadow(color: .black.opacity(0.24), radius: 3, y: 2).padding(5)
  }
  var pointer: some View {
    Path { p in
      p.move(to: .zero)
      p.addLine(to: CGPoint(x: 9, y: 7))
      p.addLine(to: CGPoint(x: 0, y: 14))
      p.closeSubpath()
    }
    .fill(accent).frame(width: 9, height: 14)
  }
}

final class Bubble {
  let panel = PetPanel(
    contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
    defer: false)
  private var timeout: DispatchWorkItem?
  init() {
    panel.title = "Claude · HumanTrainer"
    panel.backgroundColor = .clear
    panel.isOpaque = false
    panel.hasShadow = false
    panel.level = .floating
    panel.ignoresMouseEvents = true
    panel.hidesOnDeactivate = false
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
  }
  func hide() {
    timeout?.cancel()
    timeout = nil
    panel.orderOut(nil)
  }
  func present(_ text: String?, beside pet: NSWindow) {
    hide()
    guard let text, pet.isVisible, let bounds = pet.screen?.visibleFrame else { return }
    let left = pet.frame.midX > bounds.midX
    let view = NSHostingView(rootView: BubbleView(bodyText: String(text.prefix(200)), onLeft: left))
    panel.contentView = view
    let size = view.fittingSize
    let x = left ? pet.frame.minX - size.width + 14 : pet.frame.maxX - 14
    let y = pet.frame.midY + 21 - size.height / 2
    let pos = NSPoint(
      x: max(bounds.minX, min(x, bounds.maxX - size.width)),
      y: max(bounds.minY, min(y, bounds.maxY - size.height)))
    panel.setFrame(NSRect(origin: pos, size: size), display: true)
    panel.orderFrontRegardless()
    let work = DispatchWorkItem { [weak self] in self?.hide() }
    timeout = work
    DispatchQueue.main.asyncAfter(
      deadline: .now() + min(18, 6 + Double(text.count) / 8), execute: work)
  }
}
