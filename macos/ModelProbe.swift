// Optional integration test. The supplied port belongs to the local mock server.
import Foundation

@main struct ModelProbe {
  static func main() async throws {
    let port = Int(CommandLine.arguments[1])!
    let root = "http://127.0.0.1:\(port)"
    for usesMessages in [false, true] {
      var api = ChatAPI(
        endpoint: root + (usesMessages ? "/messages" : "/chat"), model: "test",
        messages: usesMessages)
      api.shareNotes = usesMessages
      let request = try api.request(
        text: "demo", en: true, notes: ["local-only-test"], token: "unit-test-token")
      let result = try await api.send(request)
      precondition(result == "hello")
      api.endpoint = root + "/redirect"
      do {
        _ = try await api.send(api.request(text: "test", en: true, notes: [], token: "test"))
        fatalError("unexpected redirect")
      } catch ChatError.http(307) {}
    }
    print("Both mock API protocols and blocked redirects passed.")
  }
}
