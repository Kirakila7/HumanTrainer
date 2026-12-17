import Foundation

// The Chinese source row identifies the exercise in both languages, including older logs.
// Translate within that row so repeated answer strings keep their context.
struct Glossary {
  typealias Bank = [String: [[String]]]
  let translations: [String: [String: String]]

  init(source: Bank, english: Bank) {
    var result = [String: [String: String]]()
    for (topic, rows) in source {
      guard let other = english[topic], other.count == rows.count else { continue }
      for (row, translated) in zip(rows, other) where row.count == 5 && translated.count == 5 {
        result[row[0]] = Dictionary(uniqueKeysWithValues: zip(row, translated))
      }
    }
    translations = result
  }
  func translate(_ text: String, for prompt: String) -> String {
    translations[prompt]?[text] ?? text
  }
}

enum Message {
  case ready, acknowledged, paused, rest, focus, done, finished, expired, check, snap, hint
  func text(_ en: Bool) -> String {
    let pair: (String, String)
    switch self {
    case .ready: pair = ("定个小目标吧。本小姐负责监督。", "Pick a goal. I’ll keep you on track.")
    case .acknowledged: pair = ("收到，继续吧！", "Got it. Keep going!")
    case .paused: pair = ("计时已暂停，放心休息。", "Timer paused. Take a breather.")
    case .rest: pair = ("看看远处，让眼睛休息一下。", "Rest your eyes. Look into the distance.")
    case .focus: pair = ("好好专注，本小姐会盯着你。", "Stay focused. I’m watching you.")
    case .done: pair = ("训练完成！起来走走吧。", "Session complete! Take a short walk.")
    case .finished: pair = ("已记录本轮的专注时间。", "I saved your focus time.")
    case .expired: pair = ("休息结束。准备好就开始下一轮。", "Break over. Start when you’re ready.")
    case .check: pair = ("例行抽查！30 秒内点一下对勾。", "Check in within 30 seconds.")
    case .snap: pair = ("啪！本小姐的鞭子可没下班。", "Snap! My whip is still on duty.")
    case .hint: pair = ("先做最简单的一步吧。", "Start with the easiest step.")
    }
    return en ? pair.1 : pair.0
  }
}
