"use strict";
const $ = (s) => document.querySelector(s);
const iconPaths = {
  train:
    "M2 11 8 5l11 11-6 6z M5 14l-2 2 5 5 2-2M13 8l4-4m-2-2 7 7m-2-7 2 2 M16 11l4-4",
  chart: "M4 4v16h17M8 15v-4m5 4V5m5 10V8",
  cup: "M6 3h12v6a6 6 0 0 1-12 0zM6 5H2c0 5 1 7 5 7M18 5h4q0 7-5 7M12 16v5m-4 0h8",
  settings:
    "M9 3l1-1h4l1 3 2 1 3-.5 2 4-2 2v2l2 2-2 4-3-.5-2 1-1 3h-4l-1-3-2-1-3 .5-2-4 2-2v-2l-2-2 2-4 3 .5 2-1z M15.5 12a3.5 3.5 0 1 1-7 0 3.5 3.5 0 1 1 7 0",
  sound: "M3 9h4l5-5v16l-5-5H3zM16 8q4 4 0 8m3-11q6 7 0 14",
  mute: "M3 9h4l5-5v16l-5-5H3zM16 9l6 6m0-6-6 6",
  clock: "M12 6v6l4 2M22 12a10 10 0 1 1-20 0 10 10 0 1 1 20 0",
  book: "M12 6q-5-3-10-1v14q5-2 10 1 5-3 10-1V5q-5-2-10 1v14",
  goal: "M19 10a8 8 0 1 1-6-6m1 8a3 3 0 1 1-3-3m0 3L21 2m-4 4V2m0 4h5",
  play: "M6 4v16l14-8z",
  pause: "M8 5v14m8-14v14",
  coffee:
    "M3 9h14v6q0 6-6 6H9q-6 0-6-6zM17 10h2a3 3 0 0 1 0 6h-2M6 3v2m4-3v3m4-2v2",
  check: "M4 12l5 5L20 6",
  close: "M6 6l12 12M6 18 18 6",
  heart: "M12 21 3 12C-3 4 8 0 12 7c4-7 15-3 9 5z",
  flame:
    "M10 2q0 6-4 10l-1-3C-3 27 27 25 19 9l-2 3q0-6-7-10zM12 14q-5 7 0 7t0-7",
  bolt: "M14 2 4 14h7l-1 8 10-12h-7z",
  edit: "M16 4l4 4M4 20l1-5L17 3q1-1 2 0l2 2q1 1 0 2L9 19z",
};
function icon(id) {
  return (
    '<svg aria-hidden="true" viewBox="0 0 24 24" fill="' +
    (id === "play" ? "currentColor" : "none") +
    '" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="' +
    iconPaths[id] +
    '"/></svg>'
  );
}
document
  .querySelectorAll("[data-i]")
  .forEach((el) => (el.outerHTML = icon(el.dataset.i)));
const esc = (x) =>
  String(x ?? "").replace(/[&<>"']/g, (c) => "&#" + c.charCodeAt(0) + ";");
const btn = (act, label, cls = "", attrs = "") =>
  '<button data-act="' +
  act +
  '" class="' +
  cls +
  '" ' +
  attrs +
  ">" +
  label +
  "</button>";
const key = "humantrainer:1",
  defaultTopic = Object.keys(Trainer.topics)[0];
let data = {
  log: [],
  run: null,
  mode: "focus",
  mins: 25,
  title: "",
  topic: defaultTopic,
  custom: "",
  sound: true,
  fx: true,
  strict: true,
  checks: false,
  slacks: 0,
};
const dlg = $("dialog"),
  panel = $("#panel");
let toastHandle,
  fxHandle,
  ctx,
  ai = false,
  request = null,
  previousLine = 0;
function toast(msg) {
  clearTimeout(toastHandle);
  $(".toast").textContent = msg;
  $(".toast").hidden = false;
  toastHandle = setTimeout(() => ($(".toast").hidden = true), 3100);
}
try {
  Object.assign(data, JSON.parse(localStorage.getItem(key)) || {});
} catch {
  toast("存档读取失败，请检查浏览器存储权限。");
}
function save() {
  try {
    localStorage.setItem(key, JSON.stringify(data));
  } catch {
    toast("本地存档失败，关闭页面前请导出记录。");
  }
}
function modal(title, body) {
  $(".modal").innerHTML =
    '<div class="row"><h2 id="heading">' +
    title +
    "</h2>" +
    btn("close", icon("close"), "circle", 'aria-label="关闭"') +
    "</div>" +
    body;
  if (!dlg.open) dlg.showModal();
}
function soundIcon() {
  const b = $("#sound");
  b.title = data.sound ? "关闭音效" : "开启音效";
  b.setAttribute("aria-label", b.title);
  b.innerHTML = icon(data.sound ? "sound" : "mute");
}
function unlock() {
  if (!data.sound || !window.AudioContext) return;
  ctx ??= new AudioContext();
  if (ctx.state === "suspended") ctx.resume().catch(() => {});
}
function audio(lash = false) {
  if (!ctx || !data.sound) return;
  if (lash) {
    const buf = ctx.createBuffer(
      1,
      Math.floor(ctx.sampleRate * 0.3),
      ctx.sampleRate,
    );
    const samples = buf.getChannelData(0);
    for (let i = 0; i < samples.length; i++) {
      const t = i / samples.length;
      samples[i] =
        (Math.random() * 2 - 1) *
        (t < 0.56 ? t * 0.13 : 0.42 * Math.exp(-18 * (t - 0.56)));
    }
    const src = ctx.createBufferSource();
    src.buffer = buf;
    const filter = ctx.createBiquadFilter();
    filter.type = "bandpass";
    filter.frequency.value = 2400;
    src.connect(filter).connect(ctx.destination);
    src.start();
    return;
  }
  [523, 659, 784].forEach((freq, i) => {
    const o = ctx.createOscillator(),
      g = ctx.createGain(),
      t = ctx.currentTime + i * 0.09;
    o.frequency.value = freq;
    g.gain.setValueAtTime(0.055, t);
    g.gain.exponentialRampToValueAtTime(0.0001, t + 0.35);
    o.connect(g).connect(ctx.destination);
    o.start(t);
    o.stop(t + 0.4);
  });
}
function say(text, bounce = true) {
  $("#line").textContent = text;
  if (bounce) {
    const el = $(".girl");
    el.classList.remove("bounce");
    void el.offsetWidth;
    el.classList.add("bounce");
  }
}
function slack(manual = true) {
  if (data.run?.paused) return;
  if (manual) data.slacks++;
  save();
  if (data.strict) {
    if (data.fx) {
      document.body.classList.remove("lash");
      void document.body.offsetWidth;
      document.body.classList.add("lash");
      clearTimeout(fxHandle);
      fxHandle = setTimeout(() => document.body.classList.remove("lash"), 720);
    }
    audio(true);
    say(
      manual
        ? [
            "啪！摸鱼申请驳回。先动笔，写第一行。",
            "又想偷懒？本小姐的鞭子可没下班。",
            "第三次了！摸鱼梯度爆炸警告，先砍成 5 分钟小步吧。",
            "幻觉率飙升！别刷别的了，碳基注意力也是算力。",
            "再摸鱼就要降级回单细胞啦。来，先撑过五分钟。",
          ][
            data.slacks <= 3
              ? data.slacks - 1
              : 2 + ((data.slacks - 3) % 3)
          ]
        : Trainer.remaining(data.run) > 0
          ? "啪！抽查没回应。还在训练吗？"
          : "时间到啦！别装掉线，交作业了。",
    );
  } else
    say(
      manual
        ? "先做最小的一步吧。累了就暂停。"
        : "到时间了，把做到的部分交给我吧。",
    );
  if (manual && !data.run && data.mode === "focus" && data.slacks >= 2)
    pickMode();
}
function stats() {
  const s = Trainer.stats(data.log);
  $("#affinity").innerHTML = icon("heart") + s.hearts;
  $("#affinity").title = "好感度 · 每完成一次训练 +1";
  const metric = (i, label, n, unit) =>
    '<div class="metric"><span class="pict">' +
    icon(i) +
    "</span><div><small>" +
    label +
    "</small><b>" +
    n +
    "<em>" +
    unit +
    "</em></b></div></div>";
  $("#stats").innerHTML =
    '<div class="level"><div><div class="row"><b>Lv. ' +
    s.level +
    "　" +
    Trainer.ranks[Math.min(s.level - 1, Trainer.ranks.length - 1)] +
    "</b><small>" +
    (s.xp % 100) +
    ' / 100 XP</small></div><div class="track"><div style="width:' +
    (s.xp % 100) +
    '%"></div></div></div></div>' +
    metric("flame", "连续训练", s.streak, "天") +
    metric("clock", "今日专注", s.minutes, "分钟") +
    metric("check", "今日完成", s.today, "次");
}
function pose(which = "idle") {
  $("#portrait").src =
    "assets/mascot-claude" +
    (which === "idle" ? ".png" : "-" + which + ".webp");
}
const timer = () => '<div class="time" id="time"></div>';
function timeText(seconds) {
  $("#time").classList.toggle("wide", seconds >= 6000);
  const pad = (n) => String(n).padStart(2, "0");
  $("#time").innerHTML =
    pad(Math.floor(seconds / 60)) + "<span>:</span>" + pad(seconds % 60);
}
function pickMode() {
  const focus = data.mode === "focus";
  const tabs =
    '<div class="tabs">' +
    btn(
      "focus",
      icon("clock") + "专注计时",
      focus ? "active" : "",
      'aria-pressed="' + focus + '"',
    ) +
    btn(
      "quiz",
      icon("book") + "能力训练",
      focus ? "" : "active",
      'aria-pressed="' + !focus + '"',
    ) +
    "</div>";
  const presets = [15, 25, 45]
    .map((n) =>
      btn(
        "mins",
        n + " 分钟",
        n === data.mins ? "on" : "",
        'data-n="' + n + '"',
      ),
    )
    .join("");
  const focusUI =
    '<label for="title">' +
    icon("goal") +
    '本轮训练目标</label><input id="title" maxlength="90" placeholder="今天想完成什么？" value="' +
    esc(data.title) +
    '">' +
    '<div class="timer">' +
    btn("minus", "−", "", 'aria-label="减少一分钟"') +
    timer() +
    btn("plus", "+", "", 'aria-label="增加一分钟"') +
    "</div>" +
    '<div class="presets">' +
    presets +
    btn("custom", "自定义", ![15, 25, 45].includes(data.mins) ? "on" : "") +
    "</div>";
  const topics = Object.keys(Trainer.topics)
    .map(
      (t) =>
        "<option " +
        (data.topic === t ? "selected" : "") +
        ">" +
        t +
        "</option>",
    )
    .join("");
  const next = Trainer.next(data.topic, data.log);
  const quizUI =
    '<label for="topic">' +
    icon("goal") +
    '选择训练科目</label><select id="topic">' +
    topics +
    '<option value="ai">AI 定制训练</option></select>' +
    '<div id="syllabus"><div class="entry" style="margin-top:22px">' +
    icon("book") +
    "<div><b>" +
    (next.review ? "错题重练" : "第 " + (next.id + 1) + " 题 · 共 6 题") +
    '</b><small>本地题库 · 单选题 · 答对获得 10 XP</small></div></div><p class="hint">先独立作答，再看讲解。做错的题会优先重练，选项顺序每次随机。</p></div>';
  panel.innerHTML =
    tabs +
    (focus ? focusUI : quizUI) +
    '<div class="actions">' +
    btn("start", icon("play") + "开始训练", "primary") +
    btn("slack", icon("coffee") + "我要摸鱼", "secondary") +
    "</div>" +
    (focus && data.slacks >= 2
      ? '<div class="linkline">' +
        btn("warmup", "阻力太大？先做 5 分钟微型热身", "soft") +
        "</div>"
      : "");
  if (focus) timeText(data.mins * 60);
}
function resetCheck(r) {
  r.checkAt = Date.now() + 300000;
  r.checking = false;
}
function focusPanel(r) {
  panel.innerHTML =
    '<div class="status"><span id="state"></span>' +
    btn("quit", "结束本轮", "link") +
    '</div><h2 class="question">' +
    esc(r.title) +
    "</h2>" +
    '<div class="timer run">' +
    timer() +
    '</div><div class="track"><div id="progress"></div></div><div class="hint" id="tip"></div>' +
    '<div class="actions">' +
    btn("submit", icon("check") + "交作业", "primary") +
    btn(
      "pause",
      r.paused ? icon("play") + "继续训练" : icon("pause") + "暂停",
      "secondary",
    ) +
    "</div>" +
    '<div id="checkin" class="linkline" hidden>' +
    btn("present", "我在训练，继续", "soft") +
    "</div>" +
    '<div class="linkline">' +
    (r.paused
      ? "休息中 · 已暂停计时和督促"
      : btn("slack", "我要摸鱼", "link")) +
    "</div>";
  tick();
}
function tick() {
  const r = data.run;
  if (!r || r.mode !== "focus") return;
  const left = Trainer.remaining(r);
  timeText(left);
  $("#state").textContent = r.paused
    ? "暂停中"
    : left
      ? "● 专注中"
      : "训练到时";
  $("#progress").style.width = 100 * (1 - left / r.total) + "%";
  $("#tip").textContent = r.paused
    ? "休息好再回来，进度已保存。"
    : left
      ? "本轮 " + r.total / 60 + " 分钟 · 完成后可以提前交作业。"
      : "提交成果，或者再给自己 5 分钟。";
  if (!data.checks || r.paused || left <= 30) {
    $("#checkin").hidden = true;
  } else if (!dlg.open) {
    if (!r.checkAt) resetCheck(r);
    if (Date.now() >= r.checkAt) {
      if (!r.checking) {
        r.checking = true;
        r.checkAt = Date.now() + 30000;
        say("例行抽查！还在的话，30 秒内点一下「我在训练」。");
        audio();
      } else {
        slack(false);
        resetCheck(r);
      }
      save();
    }
    $("#checkin").hidden = !r.checking;
  }
  if (!left && !r.paused) {
    $("[data-act=pause]").textContent = "加 5 分钟";
    if (!r.notified) {
      r.notified = true;
      save();
      say("时间到！让我看看你的训练成果。");
      audio();
    }
    if (
      Date.now() - Math.max(r.end, r.graceUntil || 0) >= 30000 &&
      !r.reminded &&
      !dlg.open
    ) {
      r.reminded = true;
      save();
      slack(false);
    }
  }
  document.title =
    (r.paused ? "已暂停" : $("#time").textContent) + " · HumanTrainer";
}
function quizPanel(r) {
  panel.innerHTML =
    '<div class="status"><span>' +
    esc(r.topic) +
    (r.review ? " · 重练" : "") +
    "</span>" +
    btn("quit", "结束本轮", "link") +
    '</div><h2 class="question">' +
    esc(r.question) +
    "</h2>" +
    (r.options
      ? r.options
          .map((o, i) =>
            btn(
              "answer",
              "<b>" + "ABC"[i] + "</b>" + esc(o),
              "choice" + (r.selection === i ? " on" : ""),
              'data-n="' + i + '" aria-pressed="' + (r.selection === i) + '"',
            ),
          )
          .join("")
      : '<label for="written">你的回答</label><textarea maxlength="3500" id="written">' +
        esc(r.draft) +
        "</textarea><small>提交后题目和回答会发送至配置的模型。</small>") +
    '<div class="actions">' +
    btn("grade", icon("check") + "提交答案", "primary") +
    btn("slack", icon("coffee") + "我要摸鱼", "secondary") +
    '</div><p id="error" role="status" class="hint"></p>';
}
function render() {
  const r = data.run;
  document.title = "HumanTrainer · 能工智人训练器";
  pose(r && !r.paused ? "work" : "idle");
  soundIcon();
  stats();
  if (!r) pickMode();
  else if (r.mode === "focus") focusPanel(r);
  else quizPanel(r);
}
const aboutAI =
  '<p class="hint">用 Node 启动并设置 HT_ENDPOINT 和 HT_MODEL 可启用 AI。详见 README。离线题库始终可用。</p>';
function showAI() {
  $("#syllabus").innerHTML = ai
    ? '<label for="customTopic">想练习什么？</label><input id="customTopic" required maxlength="200" placeholder="例如，用反例检验物理直觉" value="' +
      esc(data.custom) +
      '"><p class="hint">开始后，主题会发给你配置的模型 ' +
      esc(ai) +
      "，可能产生费用。模型反馈仅供参考。</p>"
    : aboutAI;
  $("[data-act=start]").disabled = !ai;
}
async function ask(payload) {
  request = new AbortController();
  const abort = request,
    timeout = setTimeout(() => abort.abort(), 60000);
  const button = $("[data-act=" + (data.run ? "grade" : "start") + "]");
  button.disabled = true;
  button.textContent = "大小姐正在思考…";
  try {
    const res = await fetch("/ai", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(payload),
      signal: abort.signal,
    });
    if (!res.ok) throw Error();
    return await res.json();
  } finally {
    clearTimeout(timeout);
    if (request === abort) request = null;
    button.disabled = false;
  }
}
function cancel() {
  request?.abort();
  request = null;
}
async function start() {
  if (data.run || request) return;
  let r;
  if (data.mode === "focus") {
    const total = data.mins * 60;
    r = {
      mode: "focus",
      title: data.title.trim() || "自由专注",
      total,
      end: Date.now() + total * 1000,
    };
    resetCheck(r);
  } else if ($("#topic").value === "ai") {
    if (!ai || !data.custom.trim()) {
      toast("先写下想练习的主题。");
      return $("#customTopic")?.focus();
    }
    const topic = data.custom.trim();
    try {
      const result = await ask({ topic });
      r = { mode: "ai", topic, question: result.question };
    } catch {
      if ($("#topic")?.value === "ai") {
        showAI();
        $("[data-act=start]").innerHTML = icon("play") + "重新出题";
        toast("出题失败，请检查模型连接或配置。");
      }
      return;
    }
  } else r = Trainer.next(data.topic, data.log);
  data.run = r;
  save();
  render();
  say(
    r.mode === "focus"
      ? "书翻开了，计时也开始了。先把第一步做完吧。"
      : "这题你先来。本小姐保证不偷看。",
  );
}
function complete(answer, pass, feedback = "") {
  const entry = Trainer.award(data.run, answer, pass);
  entry.feedback = feedback;
  data.log.push(entry);
  data.run = null;
  if (entry.mode === "focus") data.title = "";
  save();
  render();
  if (pass) {
    pose("done");
    say("做得好！过来，让本小姐摸摸头。");
    audio();
  } else say("这一步很容易绕进去。看看讲解，我们再来。");
  const focus = entry.mode === "focus";
  const note = focus
    ? "已记录 " +
      Math.floor(entry.seconds / 60) +
      " 分 " +
      (entry.seconds % 60) +
      " 秒专注。"
    : entry.options
      ? "你选了「" +
        esc(answer) +
        "」。正确答案是「" +
        esc(entry.correct) +
        "」。"
      : "AI 点评 · 仅供参考";
  modal(
    pass ? (focus ? "训练完成！" : "答对了！") : "再想一步",
    "<p>" +
      note +
      "</p><p>" +
      esc(feedback || entry.why || answer) +
      '</p><div class="entry">' +
      icon("bolt") +
      "+" +
      entry.xp +
      " XP　" +
      icon("heart") +
      "+" +
      Number(pass) +
      ' 好感度</div><div class="actions">' +
      btn("close", "回训练室", "secondary") +
      btn(
        entry.mode === "ai" ? "aiNext" : focus ? "repeat" : "start",
        focus ? "再来一轮" : pass ? "下一题" : "再练一次",
        "primary",
      ) +
      "</div>",
  );
}
function submission() {
  const r = data.run;
  modal(
    "交作业",
    "<p>" +
      esc(r.title) +
      '</p><label for="result">完成了什么？</label><textarea id="result" maxlength="1500" placeholder="记录成果或下一步，保存在这台设备。">' +
      esc(r.draft) +
      '</textarea><p class="hint">本轮为自评。提交即确认完成，不会将内容发给模型。</p><div class="actions">' +
      btn("close", "返回", "secondary") +
      btn("confirm", "确认完成", "primary") +
      "</div>",
  );
}
async function grade() {
  const r = data.run;
  if (request || !r) return;
  if (r.options) {
    if (r.selection == null) {
      $("#error").textContent = "先选一个答案。";
      return;
    }
    const answer = r.options[r.selection];
    complete(answer, answer === r.correct);
    return;
  }
  if (!r.draft?.trim()) return $("#written").focus();
  const answer = r.draft;
  $("#written").disabled = true;
  try {
    const result = await ask({ topic: r.topic, question: r.question, answer });
    if (r === data.run) complete(answer, result.pass, result.feedback);
  } catch {
    if (r !== data.run) return;
    $("#written").disabled = false;
    $("#error").textContent = "点评请求失败。回答已保留，请检查服务后重试。";
    $("[data-act=grade]").textContent = "重试点评";
  }
}
function showHistory() {
  const total = data.log.length,
    wins = data.log.filter((x) => x.pass).length,
    card = Trainer.modelCard(data.log, data.slacks);
  const bars = card.subjects
    .map(
      (s) =>
        '<div class="skill"><div class="row"><span>' +
        esc(s.topic) +
        "</span><small>" +
        s.passed +
        " / " +
        s.total +
        (s.review ? " · 待重练 " + s.review : "") +
        '</small></div><div class="track"><div style="width:' +
        Math.round((100 * s.passed) / s.total) +
        '%"></div></div></div>',
    )
    .join("");
  const entries = data.log
    .slice()
    .reverse()
    .map(
      (e) =>
        '<article class="entry">' +
        icon(e.pass ? "check" : "book") +
        "<div><b>" +
        esc(e.title || e.topic) +
        " · " +
        (e.pass ? "完成" : "待巩固") +
        "</b><small>" +
        new Date(e.at).toLocaleString("zh-CN") +
        "　+" +
        e.xp +
        " XP</small><details><summary>回顾训练</summary>" +
        esc(
          [e.question, e.answer, e.why, e.feedback].filter(Boolean).join("\n"),
        ) +
        "</details></div></article>",
    )
    .join("");
  modal(
    "训练记录",
    '<div class="model-card"><div class="row"><b>碳基模型评估卡 · ' +
      esc(card.rank) +
      '</b><span class="tag">' +
      esc(card.state) +
      '</span></div><small>Eval Loss ' +
      esc(card.loss) +
      "　·　共提交 " +
      total +
      " 次，完成 " +
      wins +
      ' 次</small><div class="skills">' +
      bars +
      "</div></div>" +
      (entries || '<p class="hint">交第一份作业后，记录会出现在这里。</p>') +
      '<div class="actions wrap-actions">' +
      btn("copyCard", "复制碳基战报", "primary") +
      btn("export", "导出本地记录", "secondary") +
      btn("import", "导入存档", "secondary") +
      '<input id="importFile" type="file" accept=".json,application/json" hidden>' +
      "</div>",
  );
}
function badges() {
  const s = Trainer.stats(data.log);
  const items = [
    ["破壳而出", "完成第一轮训练", s.hearts],
    [
      "专注达人",
      "累计专注满 60 分钟",
      data.log.reduce((n, x) => n + x.seconds, 0) >= 3600,
    ],
    ["知错就改", "重练答对一道错题", data.log.some((x) => x.pass && x.review)],
    ["猫都没你会摸鱼", "主动申请摸鱼 3 次", data.slacks >= 3],
    ["三日之约", "连续训练 3 天", s.streak >= 3 || s.maxStreak >= 3],
    ["能工智人", "累计获得 400 XP", s.xp >= 400],
  ];
  modal(
    "成就 · " + items.filter((i) => i[2]).length + " / " + items.length,
    items
      .map(
        ([name, note, got]) =>
          '<div class="entry ' +
          (got ? "" : "lock") +
          '"><span class="pict">' +
          icon("cup") +
          "</span><div><b>" +
          name +
          "</b><small>" +
          note +
          "</small></div>" +
          (got ? "已解锁" : "未解锁") +
          "</div>",
      )
      .join(""),
  );
}
function settings() {
  modal(
    "训练设置",
    [
      ["checks", "每 5 分钟抽查一次专注状态"],
      ["strict", "大小姐挥鞭模式"],
      ["fx", "挥鞭特效和画面震动"],
      ["sound", "训练音效"],
    ]
      .map(
        ([k, t]) =>
          '<label class="check">' +
          t +
          '<input data-setting="' +
          k +
          '" type="checkbox" ' +
          (data[k] ? "checked" : "") +
          "></label>",
      )
      .join("") +
      '<p class="hint">主动点「我要摸鱼」或计时结束、抽查提醒后 30 秒仍未回应时触发一次。关闭挥鞭模式后只用文字提醒。暂停期间停止督促。</p><p class="hint">页面需要保持打开。刷新可恢复进度，浏览器可能延迟后台提醒。不会读取其他应用。</p><div class="entry"><div><b>AI 定制训练</b>' +
      (ai ? "<small>已配置 " + esc(ai) + "</small>" : aboutAI) +
      "</div></div>" +
      btn("close", "完成", "primary", 'style="width:100%"'),
  );
}
document.addEventListener("input", (e) => {
  const el = e.target;
  if (el.id === "title") data.title = el.value;
  if (el.id === "customTopic") data.custom = el.value;
  if (["written", "result"].includes(el.id)) data.run.draft = el.value;
  if (el.dataset.setting === "checks" && data.run?.mode === "focus")
    resetCheck(data.run);
  if (el.dataset.setting) {
    data[el.dataset.setting] = el.checked;
    soundIcon();
  }
  save();
});
document.addEventListener("change", (e) => {
  if (e.target.id === "topic") {
    cancel();
    if (e.target.value === "ai") showAI();
    else {
      data.topic = e.target.value;
      save();
      pickMode();
    }
  }
  if (e.target.id === "importFile") {
    const file = e.target.files?.[0];
    if (!file) return;
    file
      .text()
      .then((text) => {
        const res = Trainer.mergeLog(data.log, JSON.parse(text));
        data.log = res.log;
        save();
        render();
        showHistory();
        toast(
          res.added
            ? "已导入 " + res.added + " 条训练记录。"
            : "没有新的记录需要导入。",
        );
      })
      .catch(() => toast("存档格式无效，请选择导出的 JSON 文件。"));
    e.target.value = "";
  }
});
document.addEventListener("click", (e) => {
  const el = e.target.closest("[data-act]");
  if (!el) return;
  const a = el.dataset.act,
    r = data.run;
  unlock();
  switch (a) {
    case "close":
      dlg.close();
      break;
    case "home":
      window.scrollTo({ top: 0 });
      break;
    case "settings":
      settings();
      break;
    case "history":
      showHistory();
      break;
    case "badges":
      badges();
      break;
    case "sound":
      data.sound = !data.sound;
      soundIcon();
      unlock();
      audio();
      break;
    case "chat": {
      const hour = new Date().getHours();
      const s = Trainer.stats(data.log);
      const lines =
        hour >= 23 || hour < 5
          ? [
              "碳基显存过热啦！都这个点了，赶紧存盘去睡觉。",
              "熬夜不会让模型涌现，只会让明天 Loss 飙升。",
              "收尾后就去休息，本小姐明天再抽查你。",
            ]
          : s.streak >= 3
            ? [
                "连续训练 " + s.streak + " 天了，这波梯度下降很稳哦。",
                "本小姐承认，你比昨天稍微像个能工智人了。",
                "保持这个节奏，可别半路过拟合了。",
              ]
            : [
                "本小姐在监督你，别想用聊天拖延时间。",
                "书里写着，先做五分钟，就比零分钟强。",
                "好啦，休息也可以是计划的一部分。",
              ];
      say(lines[previousLine++ % lines.length]);
      break;
    }
    case "about":
      modal(
        "HumanTrainer · v0.1.0",
        '<p>能工智人训练器 · Claude 大小姐篇</p><p>角色原设来自 <a href="https://www.bilibili.com/opus/1239937623660691478" target="_blank" rel="noopener noreferrer">ZipZipPipe</a>。三张立绘复用 D-one MAX 的 Q 版同人改绘，比例参考冬冰及「这个刀子真甜」。插图仅供非商用，代码采用 MIT 许可。</p><p class="hint">独立同人项目。角色台词为预写文本，与所接入的模型无关。</p>',
      );
      break;
    case "focus":
    case "quiz":
      if (r) break;
      cancel();
      data.mode = a;
      pickMode();
      pose();
      say(
        a === "quiz"
          ? "挑一门来练吧。答错了就一起拆解。"
          : "写下目标，今天由本小姐来监督。",
      );
      break;
    case "custom":
      modal(
        "自定义时长",
        '<label for="minutes">专注时间（1–180 分钟）</label><input id="minutes" type="number" min="1" max="180" required value="' +
          data.mins +
          '"><div class="actions">' +
          btn("set", "确定", "primary") +
          "</div>",
      );
      break;
    case "set":
    case "plus":
    case "minus":
    case "mins":
      if (a === "set" && !$("#minutes").reportValidity()) return;
      data.mins = Math.max(
        1,
        Math.min(
          180,
          a === "set"
            ? Number($("#minutes").value)
            : a === "mins"
              ? Number(el.dataset.n)
              : data.mins + (a === "plus" ? 1 : -1),
        ),
      );
      dlg.close();
      pickMode();
      break;
    case "slack":
      slack();
      break;
    case "warmup":
      if (r) break;
      data.mins = 5;
      if (!data.title.trim()) data.title = "5 分钟微型热身";
      start();
      say("很好，五分钟起步不丢人。先把最容易的一小步推完！");
      break;
    case "start":
      dlg.close();
      start();
      break;
    case "repeat":
      data.title = data.log.at(-1).title;
      dlg.close();
      start();
      break;
    case "aiNext":
      dlg.close();
      $("#topic").value = "ai";
      showAI();
      break;
    case "present":
      resetCheck(r);
      tick();
      say("收到。专心做事吧，我不打扰你。");
      break;
    case "pause":
      resetCheck(r);
      if (r.paused) {
        Trainer.resume(r);
        say("回来了？很好，继续。");
      } else if (Trainer.remaining(r) === 0) {
        r.total += 300;
        r.end = Date.now() + 300000;
        r.reminded = r.notified = false;
        say("再给你五分钟，收个尾吧。");
      } else {
        Trainer.stop(r);
        say("休息一下吧，我帮你看着进度。");
      }
      render();
      break;
    case "quit":
      modal(
        "结束本轮？",
        '<p>放弃本轮进度和草稿，不计入训练记录。</p><div class="actions">' +
          btn("close", "返回", "secondary") +
          btn("discard", "放弃本轮", "primary") +
          "</div>",
      );
      break;
    case "discard":
      cancel();
      data.run = null;
      dlg.close();
      render();
      say("没关系，下次我们把目标定小一些。");
      break;
    case "submit":
      resetCheck(r);
      submission();
      break;
    case "confirm":
      if (!r.draft?.trim()) {
        $("#result").required = true;
        $("#result").value = "";
        $("#result").reportValidity();
        return;
      }
      complete(r.draft, true);
      break;
    case "answer":
      r.selection = Number(el.dataset.n);
      quizPanel(r);
      $('[data-n="' + r.selection + '"]').focus();
      break;
    case "grade":
      grade();
      break;
    case "export": {
      const link = document.createElement("a");
      link.href = URL.createObjectURL(
        new Blob([JSON.stringify(data.log, null, 2)], {
          type: "application/json",
        }),
      );
      link.download = "humantrainer.json";
      link.click();
      setTimeout(() => URL.revokeObjectURL(link.href), 2000);
      break;
    }
    case "import":
      $("#importFile")?.click();
      break;
    case "copyCard": {
      const text = Trainer.modelCard(data.log, data.slacks).text;
      const done = () => toast("碳基战报已复制，去晒卡吧！");
      if (navigator.clipboard?.writeText)
        navigator.clipboard.writeText(text).then(done, () => {
          toast("复制失败，请检查浏览器剪贴板权限。");
        });
      else {
        const box = document.createElement("textarea");
        box.value = text;
        document.body.append(box);
        box.select();
        document.execCommand("copy");
        box.remove();
        done();
      }
      break;
    }
  }
  save();
});
dlg.addEventListener("close", () => {
  const r = data.run;
  if (
    r &&
    r.mode === "focus" &&
    !r.paused &&
    Trainer.remaining(r) === 0 &&
    !r.reminded
  ) {
    r.graceUntil = Date.now();
    save();
  }
});
document.addEventListener("keydown", (e) => {
  if (e.key === "Enter" && e.target.id === "minutes")
    $("[data-act=set]").click();
  if (e.key === "Enter" && ["title", "customTopic"].includes(e.target.id))
    $("[data-act=start]").click();
});
say(
  data.run
    ? "进度还在。接着上次的训练吧。"
    : "今天也要好好训练哦，碳基小笨蛋！",
  false,
);
render();
setInterval(tick, 500);
setInterval(stats, 60000);
if (location.protocol !== "file:")
  fetch("/config")
    .then((res) => res.json())
    .then((c) => {
      ai = c.model;
      if ($("#topic")?.value === "ai") showAI();
    })
    .catch(() => {});
