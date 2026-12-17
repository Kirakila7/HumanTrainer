import Foundation

enum DialogueTests {
  static func run() throws {
    let now = Date(timeIntervalSince1970: 500)
    let gate = TalkGate(last: now)
    assert(!gate.due(at: now + 599, interval: 10, focusing: true, visible: true, occupied: false))
    assert(gate.due(at: now + 600, interval: 10, focusing: true, visible: true, occupied: false))
    for (minutes, focus, visible, busy) in [
      (0, true, true, false), (5, false, true, false), (10, true, false, false),
      (10, true, true, true),
    ] {
      assert(
        !gate.due(
          at: now + 4000, interval: minutes, focusing: focus, visible: visible, occupied: busy))
    }
    let entries = ["牛顿第二定律 F = ma", "The capital of Italy is Rome.", "木星是太阳系行星"]
    assert(LocalLibrary.search("请问牛顿第二定律是什么？", in: entries).first == entries[0])
    assert(LocalLibrary.search("What is the capital of Italy?", in: entries).first == entries[1])
    assert(LocalLibrary.search("橘子", in: entries).isEmpty)
    let paragraph = String(repeating: "段落。", count: 350) + "刹车距离变为四倍"
    let excerpt = LocalLibrary.search("刹车距离", in: [paragraph]).first!
    assert(excerpt.contains("刹车距离变为四倍") && excerpt.count <= 400)
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: dir) }
    let url = dir.appendingPathComponent("test.json")
    var lib = LocalLibrary()
    lib.notes = entries.joined(separator: "\n")
    lib.zh = "甲\n乙"
    assert(lib.phrase(en: false, avoiding: "甲") == "乙")
    try lib.save(to: url)
    let saved = try JSONDecoder().decode(LocalLibrary.self, from: Data(contentsOf: url))
    assert(saved.notes == lib.notes)
    var api = ChatAPI(endpoint: "https://example.org/api", model: "mock")
    let invalid = [
      "http://example.org/", "file:///tmp/x", "https://user@host/", "https://host/?key=bad",
      "https://host/#123",
    ]
    for endpoint in invalid {
      var a = api
      a.endpoint = endpoint
      assert((try? a.checkedURL()) == nil)
    }
    let noShare = try api.request(text: "Q", en: true, notes: ["private-note"], token: "dummy")
    assert(noShare.value(forHTTPHeaderField: "Authorization") == "Bearer dummy")
    let payload = String(decoding: noShare.httpBody!, as: UTF8.self)
    assert(!payload.contains("private-note") && !payload.contains("dummy"))
    api.shareNotes = true
    api.messages = true
    let shared = try api.request(
      text: "Q", en: false, notes: ["first-hit", "second-hit", "third-hit"], token: "dummy")
    let body = String(decoding: shared.httpBody!, as: UTF8.self)
    assert(body.contains("first-hit") && body.contains("second-hit") && !body.contains("third-hit"))
    assert(
      shared.value(forHTTPHeaderField: "x-api-key") == "dummy"
        && shared.value(forHTTPHeaderField: "Authorization") == nil)
    assert((try? api.decode(Data("{}".utf8), code: 200)) == nil)
    assert((try? api.decode(Data("{}".utf8), code: 401)) == nil)
    print("Speech limits, bilingual search, local storage and request isolation passed.")
  }
}
