const { chromium } = require("playwright");
const assert = require("node:assert/strict");
const { pathToFileURL } = require("node:url");
(async () => {
  const browser = await chromium.launch();
  try {
    const page = await browser.newPage({
      viewport: { width: 1366, height: 870 },
    });
    page.setDefaultTimeout(4000);
    const errors = [];
    page.on("pageerror", console.error);
    page.on("pageerror", (e) => errors.push(e.message));
    const act = (a) =>
      page
        .locator('[data-act="' + a + '"]:visible')
        .last()
        .click();
    const state = () =>
      page.evaluate(() => JSON.parse(localStorage.getItem("humantrainer:1")));
    const url = pathToFileURL(process.cwd() + "/index.html").href;
    // The field guide should still work when no application scripts run.
    const reader = await browser.newPage({
      javaScriptEnabled: false,
      viewport: { width: 320, height: 820 },
    });
    await reader.goto(url);
    await reader.locator(".field-guide summary").click();
    assert.equal(await reader.locator(".field-guide h2:visible").count(), 3);
    assert.ok(
      await reader.evaluate(
        () => document.documentElement.scrollWidth <= innerWidth,
      ),
    );
    await reader.close();
    await page.goto(url);
    const title = await page.title();
    assert.match(title, /HumanTrainer.*专注计时器/);
    assert.equal(await page.locator("h1").count(), 1);
    const metadata = JSON.parse(
      await page.locator('script[type="application/ld+json"]').textContent(),
    );
    assert.equal(metadata.name, await page.locator("h1").innerText());
    assert.equal(
      metadata.inLanguage,
      await page.locator("html").getAttribute("lang"),
    );
    assert.equal(
      metadata.screenshot,
      await page.locator('meta[property="og:image"]').getAttribute("content"),
    );
    if (process.env.HT_CAPTURE)
      await page.screenshot({ path: "docs/training.png", fullPage: true });
    assert(
      await page.evaluate(() => {
        document.querySelector("[data-act=slack]").click();
        return !!document.querySelector(".lash .fx");
      }),
    );
    assert.equal((await state()).slacks, 1);
    await page.waitForTimeout(760);
    await act("sound");
    assert.equal((await state()).sound, false);
    await act("settings");
    await page.locator("[data-setting=strict]").uncheck();
    await act("close");
    await act("slack");
    assert.equal(await page.locator(".lash").count(), 0);
    await act("custom");
    await page.fill("#minutes", "1");
    await act("set");
    await page.fill("#title", "<测试>");
    await act("start");
    assert.match(await page.title(), /[0-9]:[0-9]{2} · HumanTrainer/);
    await act("pause");
    await page.reload();
    assert((await state()).run.paused);
    assert.equal(await page.textContent(".question"), "<测试>");
    await act("pause");
    await page.evaluate(() => {
      const s = JSON.parse(localStorage.getItem("humantrainer:1"));
      s.run.end = Date.now() - 32000;
      localStorage.setItem("humantrainer:1", JSON.stringify(s));
    });
    await page.reload();
    assert((await state()).run.reminded);
    await act("pause");
    assert.equal((await state()).run.total, 360);
    await act("submit");
    await page.fill("#result", "完成");
    await act("confirm");
    assert.equal((await state()).log[0].seconds, 60);
    await act("close");
    assert.equal(await page.title(), title);
    await act("quiz");
    await act("start");
    for (const pass of [false, true]) {
      const q = (await state()).run;
      assert.equal(q.id, 0);
      assert.equal(q.review, pass);
      const i = q.options.findIndex((x) => (x === q.correct) === pass);
      await page.locator('[data-n="' + i + '"]').click();
      await act("grade");
      assert.equal((await state()).log.at(-1).pass, pass);
      await act(pass ? "close" : "start");
    }
    await act("history");
    assert.equal(await page.locator("dialog details").count(), 3);
    const download = page.waitForEvent("download");
    await act("export");
    assert.equal((await download).suggestedFilename(), "humantrainer.json");
    await act("close");
    await act("badges");
    assert((await page.textContent("dialog")).includes("知错就改"));
    await act("close");
    await act("focus");
    await act("custom");
    await page.fill("#minutes", "180");
    await act("set");
    for (const width of [320, 375, 390, 768, 781, 850, 1024, 1440]) {
      await page.setViewportSize({ width, height: 820 });
      const overflow = await page.evaluate(() =>
        [
          document.documentElement,
          ...document.querySelectorAll(".panel,.timer,nav,#stats"),
        ]
          .filter((el) => el.scrollWidth > el.clientWidth + 1)
          .map((el) => el.className),
      );
      assert.deepEqual(
        overflow,
        [],
        String(width) + "px " + overflow.join(","),
      );
    }
    await act("settings");
    await page.locator("[data-setting=checks]").check();
    await act("close");
    await act("start");
    await page.evaluate(() => {
      const s = JSON.parse(localStorage.getItem("humantrainer:1"));
      s.run.checkAt = Date.now() - 5000;
      localStorage.setItem("humantrainer:1", JSON.stringify(s));
    });
    await page.reload();
    await act("present");
    assert.equal((await state()).run.checking, false);
    await act("quit");
    await act("discard");
    assert.equal((await state()).run, null);
    const { createServer } = await import("../server.mjs");
    const { once } = require("node:events");
    const mock = require("node:http").createServer(async (req, res) => {
      let input = "";
      for await (const part of req) input += part;
      const user = JSON.parse(JSON.parse(input).messages[1].content);
      const result = user.answer
        ? { pass: true, feedback: "单位正确。" }
        : { question: "加速度的单位是什么？" };
      res.end(
        JSON.stringify({
          choices: [{ message: { content: JSON.stringify(result) } }],
        }),
      );
    });
    mock.listen(0, "127.0.0.1");
    await once(mock, "listening");
    const server = createServer({
      HT_ENDPOINT: "http://127.0.0.1:" + mock.address().port,
      HT_MODEL: "mock",
    });
    try {
      server.listen(0, "127.0.0.1");
      await once(server, "listening");
      await page.goto("http://127.0.0.1:" + server.address().port);
      await act("quiz");
      await page.selectOption("#topic", "ai");
      await page.fill("#customTopic", "物理");
      await act("start");
      await page.fill("#written", "m/s²");
      await act("grade");
      await page.getByText("单位正确。").waitFor();
      assert.equal((await state()).log[0].pass, true);
    } finally {
      mock.close();
      server.close();
    }
    assert.deepEqual(errors, []);
    console.log("Chromium UI passed");
  } finally {
    await browser.close();
  }
})().catch((e) => {
  console.error(e);
  process.exitCode = 1;
});
