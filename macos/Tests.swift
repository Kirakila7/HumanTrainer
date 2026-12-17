import Foundation

@main struct Tests {
  static func main() throws {
    let t = Date(timeIntervalSince1970: 1234)
    var s = Cycle()
    assert(s.remaining(t) == 1500)
    s.toggle(at: t)
    s.toggle(at: t + 10)
    assert(s.paused && s.remaining(t + 9999) == 1490)
    s = try JSONDecoder().decode(Cycle.self, from: JSONEncoder().encode(s))
    s.toggle(at: t + 20)
    assert(s.remaining(t + 21) == 1489)
    assert(!s.advance(to: t + 1509))
    assert(s.advance(to: t + 1510))
    assert(s.stage == .rest && s.remaining(t + 1511) == 299)
    assert(s.advance(to: t + 1810) && s.stage == .ready)
    for i in 2...5 {
      let start = t + Double(i * 3000)
      s.toggle(at: start)
      s.advance(to: start + 1500)
      assert(s.log.count == i)
      assert(s.stage == (i == 4 ? .longRest : .rest))
      assert(s.remaining(start + 1500) == (i == 4 ? 900 : 300))
      s.finishEarly(at: start + 1501)
    }
    s.focus = 1
    s.toggle(at: t + 20000)
    s.advance(to: t + 50000)
    assert(s.stage == .ready && s.log.count == 6 && s.rounds == 2)
    assert(!s.advance(to: t + 60000))
    s.toggle(at: t + 60001)
    s.finishEarly(at: t + 60013)
    assert(s.log.last?.seconds == 12 && s.log.last?.tomato == false && s.rounds == 2)
    let json = try Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]))
    let bank = try JSONDecoder().decode([String: [[String]]].self, from: json)
    assert(bank.values.flatMap { $0 }.count == 18)
    for (topic, rows) in bank {
      let first = Exercise.next(topic: topic, bank: rows, log: [])!
      let missed = Record(at: t, title: topic, question: first.prompt, passed: false)
      assert(Exercise.next(topic: topic, bank: rows, log: [missed])?.prompt == first.prompt)
      var passed = missed
      passed.passed = true
      assert(
        Exercise.next(topic: topic, bank: rows, log: [missed, passed])?.prompt != first.prompt)
    }
    print("Cycle, persistence, rest, early stop, wake and practice tests passed.")
  }
}
