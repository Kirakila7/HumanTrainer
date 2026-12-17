import SwiftUI
import UniformTypeIdentifiers

struct ChatView: View {
  @ObservedObject var c: Coach
  @ObservedObject var talk: Companion
  @Binding private var pane: Int
  @Binding private var notes: Bool
  @Binding private var draft: LocalLibrary
  @Binding private var config: ChatAPI

  init(c: Coach, talk: Companion) {
    self.c = c
    self.talk = talk
    let fields = ObservedObject(wrappedValue: talk).projectedValue
    _draft = fields.libraryDraft
    _config = fields.apiDraft
    _pane = fields.pane
    _notes = fields.editingNotes
  }
  @State private var secret = ""
  @State private var confirmDelete = false
  @State private var feedback = ""
  private var labels: [String] {
    c.en ? ["Chat", "Timing", "Library", "API"] : ["聊天", "发言", "资料", "接口"]
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      Picker("", selection: $pane) {
        ForEach(0..<labels.count, id: \.self) { i in Text(labels[i]).tag(i) }
      }.labelsHidden().pickerStyle(.segmented)
      switch pane {
      case 0: chat
      case 1: timing
      case 2: editor
      default: api
      }
    }
    .onChange(of: pane) { _ in
      feedback = ""
      confirmDelete = false
    }
    .onChange(of: c.en) { _ in feedback = "" }
    .onDisappear { secret = "" }
  }
  private var chat: some View {
    VStack(alignment: .leading, spacing: 9) {
      HStack {
        Circle().fill(talk.api.enabled ? green : accent).frame(width: 6, height: 6)
        Text(talk.api.enabled ? talk.api.model : c.tr("离线模式", "Offline")).lineLimit(1).font(
          .caption)
        Spacer()
        Button(c.tr("试说一句", "Preview")) { talk.preview(c) }.buttonStyle(.plain).foregroundColor(
          accent
        ).disabled(talk.busy)
      }
      ScrollView {
        VStack(alignment: .leading, spacing: 8) {
          Text("CLAUDE  /  " + (talk.source.isEmpty ? c.tr("大小姐", "Coach") : talk.source))
            .font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundColor(accent)
          Text(
            talk.reply.isEmpty
              ? c.tr(
                "想练点什么？试试问我「刹车距离」，或者在资料里写下你的知识笔记。",
                "Ask about “stopping distance” or add your own notes in Library.") : talk.reply
          )
          .textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
        }.frame(maxWidth: .infinity, alignment: .leading)
      }.padding(11).frame(height: 132).background(surface, in: RoundedRectangle(cornerRadius: 10))
      if !talk.notice.isEmpty {
        Text(talk.notice).font(.caption).foregroundColor(amber).fixedSize(
          horizontal: false, vertical: true)
      }
      Text(
        talk.api.enabled
          ? c.tr("单轮提问 · 内容将发给已配置的模型", "Single turn · Sent to your configured model")
          : c.tr("本地关键词匹配，没找到时使用台词。", "Local keyword search with a fallback line.")
      )
      .font(.caption).foregroundColor(muted)
      HStack {
        TextField(c.tr("问问大小姐…", "Ask Claude…"), text: $talk.input).textFieldStyle(.plain)
          .onSubmit { talk.chat(c) }.onChange(of: talk.input) { v in
            if v.count > 800 { talk.input = String(v.prefix(800)) }
          }
        if talk.busy {
          ProgressView().controlSize(.small)
          Button(c.tr("取消", "Cancel")) { talk.cancel() }.buttonStyle(.plain)
        } else {
          Button {
            talk.chat(c)
          } label: {
            Image(systemName: "arrow.up.circle.fill").font(.system(size: 24)).foregroundColor(
              accent)
          }
          .keyboardShortcut(.defaultAction)
          .accessibilityLabel(c.tr("发送", "Send")).buttonStyle(.plain).disabled(
            talk.input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
      }.padding(9).background(surface, in: RoundedRectangle(cornerRadius: 10))
    }
  }
  private var timing: some View {
    VStack(alignment: .leading, spacing: 12) {
      Toggle(c.tr("桌面气泡", "Speech bubbles"), isOn: $talk.bubbles)
      Toggle(c.tr("系统语音朗读", "Read aloud"), isOn: $talk.voice)
      if !c.sound && talk.voice { hint(c.tr("请开启顶部声音开关。", "Enable sound in the header.")) }
      Picker(c.tr("主动发言间隔", "Auto interval"), selection: $talk.interval) {
        Text(c.tr("仅手动", "Manual only")).tag(0)
        ForEach([5, 10, 15, 30, 60], id: \.self) { n in Text(String(n) + c.tr(" 分钟", " min")).tag(n)
        }
      }
      hint(
        c.tr(
          "仅在专注中主动鼓励。暂停、休息、隐藏或仅显示计时条时保持安静。手动提问和预览不受间隔限制。",
          "Encouragement only during focus. Quiet on breaks, when paused, hidden or timer-only. Questions and previews bypass the interval."
        ))
      hint(c.tr("计时结束铃声和抽查由「设置」单独控制。", "Timer sounds and check-ins are separate in Settings."))
      Button(c.tr("预览本地台词", "Preview local line")) { talk.preview(c) }.buttonStyle(
        KeyStyle(fill: accent))
    }.toggleStyle(.switch).controlSize(.small)
  }
  private func hint(_ text: String) -> some View {
    Text(text).font(.caption).foregroundColor(muted).fixedSize(horizontal: false, vertical: true)
  }
  private var content: Binding<String> {
    if notes { return $draft.notes }
    return c.en ? $draft.en : $draft.zh
  }
  private var editor: some View {
    VStack(alignment: .leading, spacing: 8) {
      Picker("", selection: $notes) {
        Text(c.tr("中文语料库", "English lines")).tag(false)
        Text(c.tr("知识库", "Knowledge")).tag(true)
      }.labelsHidden().pickerStyle(.segmented)
      hint(
        notes
          ? c.tr(
            "一行一条笔记，建议包含关键词。中英文共用。",
            "One note per line. Include useful keywords. Shared across languages.")
          : c.tr(
            "每行一句，主动鼓励时随机选取。切换语言可编辑英文。", "One line per nudge. Switch language to edit Chinese."))
      TextEditor(text: content).font(.system(size: 12)).scrollContentBackground(.hidden)
        .padding(6).frame(height: 129).background(surface, in: RoundedRectangle(cornerRadius: 9))
        .disableAutocorrection(true)
      HStack {
        Text(
          feedback.isEmpty
            ? String(LocalLibrary.lines(content.wrappedValue).count)
              + c.tr(" 条 · 每区 256 KB", " entries · 256 KB each") : feedback
        )
        .font(.caption).foregroundColor(feedback.isEmpty ? muted : amber).lineLimit(2)
        Spacer()
        Button(c.tr("追加文件", "Append file")) { importText() }.buttonStyle(.plain).foregroundColor(
          accent)
      }
      Button(c.tr("保存资料", "Save library")) {
        do {
          try talk.setLibrary(draft)
          feedback = c.tr("已保存在本机", "Saved locally")
        } catch { feedback = c.tr("保存失败，请检查文件大小。", "Save failed. Check size.") }
      }.buttonStyle(KeyStyle(fill: accent))
    }.onChange(of: content.wrappedValue) { _ in feedback = "" }
  }
  private func importText() {
    let picker = NSOpenPanel()
    picker.allowedContentTypes = [.plainText, UTType(filenameExtension: "md") ?? .plainText]
    picker.allowsMultipleSelection = false
    c.fileDialog?(true)
    defer { c.fileDialog?(false) }
    guard picker.runModal() == .OK, let url = picker.url else { return }
    do {
      let handle = try FileHandle(forReadingFrom: url)
      defer { try? handle.close() }
      let data = try handle.read(upToCount: LocalLibrary.maxBytes + 1) ?? Data()
      guard
        data.count + content.wrappedValue.utf8.count + (content.wrappedValue.isEmpty ? 0 : 1)
          <= LocalLibrary.maxBytes,
        let value = String(data: data, encoding: .utf8)
      else { throw CocoaError(.fileReadCorruptFile) }
      content.wrappedValue += (content.wrappedValue.isEmpty ? "" : "\n") + value
    } catch { feedback = c.tr("请选择 256 KB 内的 UTF-8 文本", "Use UTF-8 text within 256 KB") }
  }
  private var api: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 9) {
        Toggle(c.tr("使用语言模型", "Use language model"), isOn: $config.enabled)
        Picker(c.tr("协议", "Protocol"), selection: $config.messages) {
          Text("Chat Completions").tag(false)
          Text("Anthropic Messages").tag(true)
        }
        TextField(c.tr("完整接口地址", "Full endpoint URL"), text: $config.endpoint)
        hint(config.messages ? "https://…/v1/messages" : "https://…/v1/chat/completions")
        TextField(c.tr("模型 ID", "Model ID"), text: $config.model)
        SecureField(
          config.account == talk.api.account && talk.api.hasKey
            ? c.tr("Key 已保存，留空保留", "Saved key · Blank to keep")
            : c.tr("API Key（本机可留空）", "API key · Optional for local"), text: $secret)
        hint(c.tr("密钥保存在本机钥匙串。", "Keys are saved in macOS Keychain."))
        Toggle(c.tr("主动鼓励也使用模型", "Generate nudges with AI"), isOn: $config.automatic).disabled(
          !config.enabled)
        Toggle(c.tr("提问时附带匹配的资料", "Include matches when asking"), isOn: $config.shareNotes)
          .disabled(!config.enabled)
        hint(
          c.tr(
            "仅发本轮问题。可选附带最多两条匹配片段。主动鼓励只发固定提示，不发目标。服务商可能计费。",
            "Only your question and up to two optional excerpts are sent. Nudges send a fixed prompt. Charges may apply."
          ))
        if config.account != talk.api.account && talk.api.hasKey {
          hint(c.tr("更换接口或协议将移除原密钥。", "Changing the endpoint or protocol removes the old key."))
        }
        if !feedback.isEmpty { Text(feedback).font(.caption).foregroundColor(amber) }
        HStack {
          Button(c.tr("保存配置", "Save")) {
            do {
              try talk.configure(config, secret: secret)
              config = talk.api
              secret = ""
              feedback = c.tr("已保存", "Saved")
              talk.notice = ""
            } catch { feedback = (error as? ChatError)?.label(c.en) ?? c.tr("保存失败", "Save failed") }
          }.buttonStyle(KeyStyle(fill: accent))
          Button(confirmDelete ? c.tr("确认清除", "Confirm") : c.tr("清除配置", "Clear")) {
            guard confirmDelete else {
              confirmDelete = true
              return
            }
            do {
              try talk.forget()
              secret = ""
              config = talk.api
              confirmDelete = false
              feedback = c.tr("已清除", "Cleared")
            } catch { feedback = c.tr("钥匙串操作失败", "Keychain error") }
          }.buttonStyle(KeyStyle())
        }
      }.toggleStyle(.switch).controlSize(.small).textFieldStyle(.roundedBorder)
    }.frame(height: 320)
  }
}
