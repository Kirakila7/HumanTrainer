import test from "node:test";
import assert from "node:assert/strict";
import core from "../core.js";
import { createServer, parseModelJson } from "../server.mjs";
import http from "node:http";
import { once } from "node:events";
test("暂停和继续不计算休息时间，计时到零后不为负", () => {
  const s = { end: 101000, total: 100, mode: "focus" };
  core.stop(s, 21000);
  assert.equal(core.remaining(s, 800000), 80);
  core.resume(s, 900000);
  assert.equal(core.remaining(s, 910000), 70);
  assert.equal(core.remaining(s, 1000000), 0);
  assert.equal(core.award(s, "done", true, 1000000).seconds, 100);
});
test("24 道单选题的选项唯一，答错优先复习，做完循环", () => {
  let count = 0;
  for (const topic of Object.keys(core.topics)) {
    const log = [];
    for (let i = 0; i < 6; i++) {
      const q = core.next(topic, log);
      assert.equal(q.id, i);
      assert.equal(new Set(q.options).size, 3);
      assert(q.options.includes(q.correct));
      log.push(core.award(q, "", false, 2 * i));
      assert.equal(core.next(topic, log).review, true);
      log.push(core.award(q, q.correct, true, 2 * i + 1));
      count++;
    }
    assert.equal(core.next(topic, log).id, 0);
  }
  assert.equal(count, 24);
});
test("碳基模型评估卡、科目掌握度与导入去重", () => {
  const now = new Date(2026, 2, 1, 14).getTime();
  const log = [
    { mode: "quiz", topic: "模型直觉", id: 0, pass: false, xp: 0, at: now - 2000 },
    { mode: "quiz", topic: "模型直觉", id: 1, pass: true, xp: 10, at: now - 1000 },
  ];
  const card = core.modelCard(log, 1, now);
  assert.equal(card.loss, "0.50");
  assert.equal(card.subjects.find((x) => x.topic === "模型直觉").passed, 1);
  assert.equal(card.subjects.find((x) => x.topic === "模型直觉").review, 1);
  assert(card.text.includes("碳基模型评估卡"));
  assert.equal(core.modelCard([], 3, now).state, "摸鱼梯度爆炸");
  const merged = core.mergeLog(log, [
    log[0],
    { mode: "focus", title: "读论文", pass: true, xp: 15, seconds: 600, at: now },
    { mode: "invalid", pass: true, at: now },
  ]);
  assert.equal(merged.added, 1);
  assert.equal(merged.log.length, 3);
});
test("parseModelJson 兼容思考标签与代码块", () => {
  assert.deepEqual(
    parseModelJson('<think>先想想怎么出题</think>\n```json\n{"question":"什么是过拟合？"}\n```'),
    { question: "什么是过拟合？" },
  );
  assert.deepEqual(
    parseModelJson('好的，结果如下：{"pass":true,"feedback":"答得不错"} 完毕。'),
    { pass: true, feedback: "答得不错" },
  );
  assert.throws(() => parseModelJson("这里没有 JSON"));
});
test("跨月连续天数、失败记录和升级", () => {
  const now = new Date(2026, 2, 1, 12).getTime();
  const log = [4, 2, 1, 0].map((d) => ({
    pass: true,
    at: now - 86400000 * d,
    xp: 25,
    seconds: 60,
  }));
  log.push({ at: now, pass: false, xp: 0 });
  assert.deepEqual(core.stats(log, now), {
    streak: 3,
    maxStreak: 3,
    xp: 100,
    hearts: 4,
    level: 2,
    today: 1,
    minutes: 1,
  });
  assert.equal(core.stats(log, now + 2 * 86400000).streak, 0);
});
async function serve(t, server) {
  server.listen(0, "127.0.0.1");
  await once(server, "listening");
  t.after(() => server.close());
  return "http://127.0.0.1:" + server.address().port;
}
test("静态服务禁止读取仓库和环境文件，默认关闭模型", async (t) => {
  const url = await serve(t, createServer({}));
  for (const path of ["/.git/config", "/.env", "/server.mjs", "/ai"])
    assert.equal((await fetch(url + path)).status, 404);
  assert.equal((await fetch(url + "/")).status, 200);
  assert.deepEqual(await (await fetch(url + "/config")).json(), {
    model: null,
  });
});
test("模拟模型出题、评测、错误响应和跨来源隔离", async (t) => {
  let result,
    called = 0;
  const mock = await serve(
    t,
    http.createServer(async (req, res) => {
      assert.equal(req.headers.authorization, "Bearer test-token");
      called++;
      res.end(
        JSON.stringify({
          choices: [{ message: { content: JSON.stringify(result) } }],
        }),
      );
    }),
  );
  const url = await serve(
    t,
    createServer({
      HT_ENDPOINT: mock,
      HT_MODEL: "test",
      HT_API_KEY: "test-token",
    }),
  );
  const send = (data, origin = url) =>
    fetch(url + "/ai", {
      method: "POST",
      headers: { origin, "Content-Type": "application/json" },
      body: JSON.stringify(data),
    });
  assert.equal(
    (await send({ topic: "物理" }, "https://other.example")).status,
    403,
  );
  assert.equal(called, 0);
  result = { question: "加速度的单位？" };
  assert.deepEqual(await (await send({ topic: "物理" })).json(), result);
  const body = { topic: "物理", question: result.question, answer: "m/s²" };
  result = { pass: true, feedback: "正确" };
  assert.deepEqual(await (await send(body)).json(), result);
  result = { pass: "yes" };
  assert.equal((await send(body)).status, 502);
  assert.equal(called, 3);
});
