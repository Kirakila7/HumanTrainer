import Foundation

enum Stage: String, Codable {
  case ready = "准备专注"
  case focus = "专注中"
  case rest = "短休息"
  case longRest = "长休息"
  var isBreak: Bool { self == .rest || self == .longRest }
}

struct Record: Codable {
  // Preserve the v0.2 archive key for existing records.
  enum CodingKeys: String, CodingKey {
    case at, title, seconds, question, passed
    case completed = "tomato"
  }
  var at: Date
  var title: String
  var seconds = 0
  var completed = false
  var question: String? = nil
  var passed = true
}

struct Cycle: Codable {
  var focus = 25, short = 5, long = 15
  var stage = Stage.ready
  var target = ""
  var duration = 0
  var left = 0
  var end: Date?
  var rounds = 0
  var log: [Record] = []
  var paused: Bool { stage != .ready && end == nil }

  func remaining(_ now: Date) -> Int {
    if stage == .ready { return focus * 60 }
    guard let end else { return left }
    return max(0, min(duration, Int(ceil(end.timeIntervalSince(now)))))
  }

  private mutating func begin(_ next: Stage, minutes: Int, at now: Date) {
    stage = next
    duration = minutes * 60
    left = duration
    end = now.addingTimeInterval(Double(duration))
  }

  mutating func toggle(at now: Date) {
    if stage == .ready {
      begin(.focus, minutes: focus, at: now)
    } else if paused {
      end = now.addingTimeInterval(Double(left))
    } else {
      left = remaining(now)
      end = nil
    }
  }

  mutating func finishEarly(at now: Date) {
    if stage == .focus {
      let elapsed = duration - remaining(now)
      if elapsed > 0 {
        log.append(Record(at: now, title: label, seconds: elapsed))
      }
    }
    stage = .ready
    end = nil
  }
  var label: String {
    let text = target.trimmingCharacters(in: .whitespacesAndNewlines)
    return text.isEmpty ? "自由专注" : text
  }

  // Anchor rest to the scheduled end, even if the Mac was asleep.
  // A new focus session always needs an explicit start.
  @discardableResult mutating func advance(to now: Date) -> Bool {
    guard let deadline = end, deadline <= now else { return false }
    if stage == .focus {
      log.append(Record(at: deadline, title: label, seconds: duration, completed: true))
      rounds = rounds % 4 + 1
      let isLong = rounds == 4
      begin(isLong ? .longRest : .rest, minutes: isLong ? long : short, at: deadline)
    }
    if stage.isBreak, let end, end <= now {
      stage = .ready
      self.end = nil
    }
    return true
  }
}

struct Exercise {
  let topic: String
  let prompt: String
  let choices: [String]
  let answer: String
  let reason: String

  static func next(topic: String, bank: [[String]], log: [Record]) -> Exercise? {
    let history = log.filter { $0.question != nil && $0.title == topic }
    let rows = bank.filter { $0.count == 5 }
    let rank = rows.map { row -> (Int, Int, [String]) in
      guard let i = history.lastIndex(where: { $0.question == row[0] }) else { return (1, 0, row) }
      return (history[i].passed ? 2 : 0, i, row)
    }
    guard let row = rank.min(by: { ($0.0, $0.1) < ($1.0, $1.1) })?.2 else { return nil }
    return Exercise(
      topic: topic, prompt: row[0], choices: Array(row[1...3]).shuffled(),
      answer: row[1], reason: row[4])
  }
}
