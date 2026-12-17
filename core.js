// Questions are grouped by topic and progress from recognition to application.
const Trainer = (() => {
  const topics = {
    逻辑推理: [
      [
        "只要下雨，操场就会关闭。现在操场关闭了，能推出什么？",
        "无法确定是否下雨",
        "一定在下雨",
        "一定没下雨",
        "下雨是关闭的充分条件。检修等原因也能导致关闭。",
      ],
      [
        "所有红盒子里都有卡片。这个盒子里没有卡片，它是什么颜色？",
        "一定不是红色",
        "一定是蓝色",
        "可能是红色",
        "用逆否命题。没有卡片排除了红色，其他颜色仍有可能。",
      ],
      [
        "甲、乙、丙三人中恰有一人完成了任务。甲说「乙完成了」，乙说「我没完成」，丙说「甲没完成」。只有一句真话。谁完成了？",
        "甲",
        "乙",
        "丙",
        "甲和乙的话互相矛盾，已经占用唯一的真话。丙说的是假话，所以甲完成了。",
      ],
      [
        "如果发布就要通过测试。如果通过测试就会生成报告。已知没有生成报告，能推出什么？",
        "没有发布",
        "发布了但未通过测试",
        "不能确定是否发布",
        "发布 ⇒ 测试通过 ⇒ 生成报告。逆推可得未通过、未发布。",
      ],
      [
        "每个设计师都用过工具 A，有些工具 A 的用户会编程。哪项一定为真？",
        "有人会编程且用过 A",
        "有设计师会编程",
        "所有程序员都是设计师",
        "两组人都用 A 不能保证有交集。只保留已知的存在性结论。",
      ],
      [
        "四张卡片一面字母一面数字。桌上是 A、B、4、7。要检验「元音背面一定是偶数」，至少翻哪两张？",
        "A 和 7",
        "A 和 4",
        "B 和 7",
        "找反例需要同时检查元音和奇数。偶数背面是辅音也不违反规则。",
      ],
    ],
    物理直觉: [
      [
        "忽略空气阻力，同一高度同时静止释放铁球和木球，谁先落地？",
        "同时落地",
        "铁球",
        "木球",
        "重力与质量成正比，除以质量后两者的加速度都是 g。",
      ],
      [
        "在匀速上升的电梯中，体重秤的示数与静止时相比如何？",
        "相同",
        "更大",
        "更小",
        "速度恒定意味着加速度为零，支持力与重力平衡。",
      ],
      [
        "同一辆车速度翻倍，在相同恒定制动力下，刹车距离变成原来的几倍？",
        "4 倍",
        "2 倍",
        "8 倍",
        "动能随速度平方增加。制动力乘距离等于损失的动能。",
      ],
      [
        "光滑水平面上两个静止的小车质量比 1∶3，中间的压缩弹簧释放后，轻车与重车速率之比为多少？",
        "3∶1",
        "1∶1",
        "1∶3",
        "水平方向总动量守恒。两车动量大小相同，速度与质量成反比。",
      ],
      [
        "卫星在半径变为原来 4 倍的圆轨道上运行，中心天体不变，速率变成原来的多少？",
        "1/2",
        "1/4",
        "2 倍",
        "引力提供向心力，v² = GM/r。半径变为四倍，速度减半。",
      ],
      [
        "绝热刚性容器中，理想气体向真空自由膨胀，最终平衡温度怎么变？",
        "不变",
        "升高",
        "降低",
        "没有热交换也没有对外做功，内能不变。理想气体内能只与温度有关。",
      ],
    ],
    概率与估算: [
      [
        "独立抛一枚均匀硬币，连续 5 次正面。下一次为正面的概率是多少？",
        "50%",
        "小于 50%",
        "大于 50%",
        "各次独立。过去的结果不会改变下一次的分布。",
      ],
      [
        "价格先涨 20%，再降 20%。与原价相比如何？",
        "低 4%",
        "相同",
        "高 4%",
        "两次百分比的基数不同。1.2 × 0.8 = 0.96。",
      ],
      [
        "独立抛两次均匀硬币，已知至少一次正面，两次都是正面的概率？",
        "1/3",
        "1/2",
        "1/4",
        "排除两次反面后，正正、正反、反正等可能。",
      ],
      [
        "某工厂 1% 的零件有瑕疵。检测能发现所有瑕疵，但会把 1% 的好件误报。被标记的零件有瑕疵的概率约为多少？",
        "50%",
        "99%",
        "1%",
        "取 10000 件，100 个真阳性，99 个误报。100/199 约为 50%。",
      ],
      [
        "两枚均匀骰子独立投掷，点数之和为 7 的概率？",
        "1/6",
        "1/12",
        "1/11",
        "36 种等可能的有序组合里，有 6 种和为 7。不同的和并非等概率。",
      ],
      [
        "单次成功概率为 20%，连续独立尝试 3 次，至少成功一次的概率？",
        "48.8%",
        "60%",
        "51.2%",
        "先算三次都失败的概率 0.8³，再用 1 减去它。",
      ],
    ],
    模型直觉: [
      [
        "大模型生成时把 temperature（温度）调高，输出通常会怎样变化？",
        "更有随机性和发散度",
        "更确定且更严谨",
        "推理速度明显翻倍",
        "温度控制采样分布的平滑程度，越高越容易选到低概率词，发散但更易跑偏。",
      ],
      [
        "模型在训练集拿 100 分，但换成没见过的新题只有 40 分，这最典型地叫什么？",
        "过拟合",
        "欠拟合",
        "梯度消失",
        "死记硬背训练样本而没学到规律，正是过拟合。人类刷题背答案也会犯同款毛病。",
      ],
      [
        "如果一份评测集早就被混进模型的预训练语料里，跑分很高但实战很差，这说明什么？",
        "发生了基准数据污染",
        "模型已经出现通用智能",
        "提示词写得不够礼貌",
        "提前泄题的分数不代表真实泛化能力，这叫数据污染（contamination）。",
      ],
      [
        "大语言模型一本正经地编造不存在的论文引用，最根本的原因是什么？",
        "它在按概率续写最像真的词，而非查事实库",
        "它的显卡显存温度过高",
        "它故意想欺骗提问者",
        "自回归模型预测的是「看起来最合理的下一个 token」，高流畅度不等于事实核验。",
      ],
      [
        "同样一段任务，给模型 2 个输入输出示例（Few-shot）常比只写一段长要求更稳，为什么？",
        "示例直接锚定了格式与判断边界",
        "示例能把模型参数量变大",
        "示例会关闭模型的随机采样",
        "具体样例减少了自然语言的歧义，让模型更容易对齐你的输出分布。",
      ],
      [
        "很长的多轮对话里，模型突然忘了你第一句定下的规则，最常见的原因是？",
        "早期内容超出或稀释在上下文窗口里",
        "模型主动删掉了你的账号",
        "浏览器缓存清除了模型权重",
        "模型只在有限的上下文窗口内做注意力计算，太早的指令会被截断或注意力稀释。",
      ],
    ],
  };
  function day(t) {
    const d = new Date(t);
    return [d.getFullYear(), d.getMonth() + 1, d.getDate()].join("-");
  }
  function stats(log, now = Date.now()) {
    const wins = log.filter((x) => x.pass),
      days = new Set(wins.map((x) => day(x.at)));
    const d = new Date(now);
    if (!days.has(day(d))) d.setDate(d.getDate() - 1);
    let streak = 0;
    while (days.has(day(d))) {
      streak++;
      d.setDate(d.getDate() - 1);
    }
    let maxStreak = 0,
      current = 0,
      prev = "";
    for (const win of wins) {
      const today = day(win.at);
      if (prev === today) continue;
      const yesterday = new Date(win.at);
      yesterday.setDate(yesterday.getDate() - 1);
      current = prev === day(yesterday) ? current + 1 : 1;
      maxStreak = Math.max(maxStreak, current);
      prev = today;
    }
    const xp = log.reduce((n, x) => n + x.xp, 0);
    return {
      streak,
      maxStreak,
      xp,
      level: 1 + Math.floor(xp / 100),
      hearts: wins.length,
      today: wins.filter((x) => day(x.at) === day(now)).length,
      minutes: Math.floor(
        log
          .filter((x) => day(x.at) === day(now))
          .reduce((n, x) => n + (x.seconds || 0), 0) / 60,
      ),
    };
  }
  function next(topic, log) {
    const pool = topics[topic].map((q, id) => {
      const prev = log.filter((x) => x.topic === topic && x.id === id);
      const last = prev.at(-1);
      return { q, id, rank: !last ? 1 : last.pass ? 2 : 0, at: last?.at || 0 };
    });
    const { q, id, rank } = pool.sort(
      (a, b) => a.rank - b.rank || a.at - b.at,
    )[0];
    const [question, correct, b, c, why] = q;
    const options = [correct, b, c];
    for (let i = 2; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      [options[i], options[j]] = [options[j], options[i]];
    }
    return {
      mode: "quiz",
      topic,
      id,
      question,
      options,
      correct,
      why,
      review: rank === 0,
    };
  }
  function remaining(s, now = Date.now()) {
    return s.paused ? s.left : Math.max(0, Math.ceil((s.end - now) / 1000));
  }
  function stop(s, now = Date.now()) {
    s.left = remaining(s, now);
    s.paused = true;
  }
  function resume(s, now = Date.now()) {
    s.end = now + s.left * 1000;
    s.paused = false;
  }
  function award(run, answer, pass, now = Date.now()) {
    const timed = run.mode === "focus";
    const seconds = timed ? run.total - remaining(run, now) : 0;
    const xp = pass
      ? timed
        ? Math.min(50, 5 + Math.floor(seconds / 60))
        : 10
      : 0;
    return { ...run, answer, pass, seconds, xp, at: now };
  }
  const ranks = ["碳基萌新", "初级智人", "进阶智人", "高阶智人", "能工智人"];
  function mastery(log) {
    return Object.keys(topics).map((topic) => {
      const total = topics[topic].length;
      let passed = 0,
        review = 0;
      for (let id = 0; id < total; id++) {
        const last = log.filter((x) => x.topic === topic && x.id === id).at(-1);
        if (!last) continue;
        if (last.pass) passed++;
        else review++;
      }
      return { topic, passed, total, review };
    });
  }
  function modelCard(log, slacks = 0, now = Date.now()) {
    const s = stats(log, now);
    const rank = ranks[Math.min(s.level - 1, ranks.length - 1)];
    const quizzes = log.filter((x) => x.mode !== "focus");
    const recent = quizzes.slice(-10);
    const loss = recent.length
      ? (recent.filter((x) => !x.pass).length / recent.length).toFixed(2)
      : "--";
    const subjects = mastery(log);
    const reviews = subjects.reduce((n, x) => n + x.review, 0);
    const hour = new Date(now).getHours();
    let state = "梯度稳定";
    if (!log.length && !slacks) state = "待初始化";
    else if (hour >= 23 || hour < 5) state = "深夜算力过热（建议休眠）";
    else if (slacks >= 3 && s.today === 0) state = "摸鱼梯度爆炸";
    else if (reviews >= 2) state = "Loss 偏高（待重练）";
    else if (s.streak >= 3) state = "稳定涌现中";
    const summary = subjects
      .map((x) => x.topic + " " + x.passed + "/" + x.total)
      .join(" · ");
    const text = [
      "【碳基模型评估卡 · HumanTrainer】",
      "模型段位：Lv." + s.level + " " + rank + "（" + s.xp + " XP）",
      "当前状态：" + state + " | Eval Loss：" + loss,
      "今日进度：专注 " +
        s.minutes +
        " 分钟 · 完成 " +
        s.today +
        " 次 · 连续 " +
        s.streak +
        " 天",
      "科目掌握：" + summary,
      "摸鱼记录：" +
        slacks +
        " 次" +
        (slacks ? "（已被 Claude 大小姐重点关注）" : "（乖巧碳基）"),
    ].join("\n");
    return {
      rank,
      state,
      loss,
      subjects,
      reviews,
      text,
      ...s,
    };
  }
  function mergeLog(current, imported) {
    if (!Array.isArray(imported)) throw new Error("invalid");
    const seen = new Set(
      current.map((x) =>
        [x.at, x.mode, x.topic || x.title || "", x.id ?? ""].join("|"),
      ),
    );
    const nextLog = current.slice();
    let added = 0;
    for (const item of imported) {
      if (
        !item ||
        typeof item !== "object" ||
        !["focus", "quiz", "ai"].includes(item.mode) ||
        typeof item.at !== "number" ||
        !Number.isFinite(item.at) ||
        typeof item.pass !== "boolean"
      )
        continue;
      const clean = {
        mode: item.mode,
        at: item.at,
        pass: item.pass,
        xp:
          typeof item.xp === "number" && Number.isFinite(item.xp) && item.xp >= 0
            ? Math.min(50, Math.floor(item.xp))
            : 0,
        seconds:
          typeof item.seconds === "number" &&
          Number.isFinite(item.seconds) &&
          item.seconds >= 0
            ? Math.floor(item.seconds)
            : 0,
      };
      if (typeof item.title === "string") clean.title = item.title.slice(0, 90);
      if (typeof item.topic === "string")
        clean.topic = item.topic.slice(0, 200);
      if (typeof item.id === "number" && Number.isInteger(item.id))
        clean.id = item.id;
      if (typeof item.question === "string")
        clean.question = item.question.slice(0, 1200);
      if (typeof item.answer === "string")
        clean.answer = item.answer.slice(0, 3500);
      if (typeof item.why === "string") clean.why = item.why.slice(0, 500);
      if (typeof item.feedback === "string")
        clean.feedback = item.feedback.slice(0, 3000);
      if (typeof item.correct === "string")
        clean.correct = item.correct.slice(0, 500);
      if (item.review === true) clean.review = true;
      const sig = [
        clean.at,
        clean.mode,
        clean.topic || clean.title || "",
        clean.id ?? "",
      ].join("|");
      if (seen.has(sig)) continue;
      seen.add(sig);
      nextLog.push(clean);
      added++;
    }
    nextLog.sort((a, b) => a.at - b.at);
    return { log: nextLog, added };
  }
  return {
    topics,
    ranks,
    stats,
    next,
    remaining,
    stop,
    resume,
    award,
    mastery,
    modelCard,
    mergeLog,
  };
})();
if (typeof module !== "undefined") module.exports = Trainer;
