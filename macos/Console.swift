import AppKit
import SwiftUI

private func mono(_ size: CGFloat, _ weight: Font.Weight = .medium) -> Font {
  .system(size: size, weight: weight, design: .monospaced)
}

private struct Mark: View {
  var body: some View {
    Canvas { ctx, size in
      let s = size.width / 24
      ctx.scaleBy(x: s, y: s)
      var p = Path()
      p.move(to: CGPoint(x: 8, y: 3))
      p.addLine(to: CGPoint(x: 3, y: 21))
      p.move(to: CGPoint(x: 21, y: 3))
      p.addLine(to: CGPoint(x: 16, y: 21))
      p.move(to: CGPoint(x: 5.5, y: 12))
      p.addLine(to: CGPoint(x: 18.5, y: 12))
      ctx.stroke(
        p,
        with: .linearGradient(
          Gradient(colors: [bright, accent]), startPoint: .zero, endPoint: CGPoint(x: 18, y: 19)),
        style: StrokeStyle(lineWidth: 4, lineCap: .square))
      var dot = Path()
      dot.addEllipse(in: CGRect(x: 10, y: 17, width: 3.5, height: 3.5))
      ctx.fill(dot, with: .color(amber))
    }.accessibilityHidden(true)
  }
}

struct Mini: View {
  @ObservedObject var c: Coach
  var body: some View {
    VStack(spacing: -3) {
      if !c.tiny {
        ZStack(alignment: .bottom) {
          Ellipse().fill(baseColor.opacity(0.8)).frame(width: 105, height: 15)
            .overlay(Ellipse().stroke(c.color.opacity(0.85), lineWidth: 1.2))
            .shadow(color: c.color.opacity(0.55), radius: 5)
          Image(nsImage: c.portrait).resizable().scaledToFit()
            .shadow(color: .black.opacity(0.32), radius: 2, y: 1).padding(.bottom, 4)
          if c.lash { Whip(en: c.en) }
          if c.checking || c.cycle.stage.isBreak {
            Text(c.checking ? c.tr("在吗？", "Check in") : c.tr("休息中", "Rest"))
              .font(.system(size: 10, weight: .semibold)).padding(.horizontal, 6).padding(
                .vertical, 3
              )
              .foregroundColor(baseColor).background(c.color, in: Capsule()).offset(x: 30, y: -93)
          }
          DragArea(coach: c)
        }.frame(width: 126, height: 124)
          .help(
            c.tr("拖动移动 · 点开训练 · 右键设置", "Drag to move · Click to open · Right-click for settings"))
      }
      HStack(spacing: 5) {
        HStack(spacing: 5) {
          Image(systemName: c.cycle.stage.isBreak ? "moon.stars.fill" : "waveform.path.ecg")
            .font(.system(size: 13, weight: .bold)).foregroundColor(c.color)
          Text(c.lash && c.tiny ? c.tr("啪！", "Snap!") : c.checking ? c.tr("在吗？", "Check") : c.time)
            .font(mono(16, .bold)).tracking(-0.5).foregroundColor(bright).lineLimit(1)
            .minimumScaleFactor(0.8)
        }.frame(width: 80, height: 28).overlay(DragArea(coach: c))
          .help(c.caption + c.tr(" · 点击展开", " · Click to expand"))
        Button(action: c.toggle) {
          Image(systemName: c.symbol).font(.system(size: 10, weight: .heavy))
            .frame(width: 23, height: 23).foregroundColor(baseColor).background(
              c.color, in: Circle())
        }.buttonStyle(.plain).accessibilityLabel(c.action).help(c.action)
      }.padding(.horizontal, 6).padding(.top, 2).padding(.bottom, 5)
        .background(
          LinearGradient(
            colors: [surface, baseColor], startPoint: .topLeading, endPoint: .bottomTrailing),
          in: RoundedRectangle(cornerRadius: 14)
        )
        .overlay(
          RoundedRectangle(cornerRadius: 14).strokeBorder(c.color.opacity(0.55), lineWidth: 1)
        )
        .overlay(alignment: .bottom) {
          HStack(spacing: 3) {
            ForEach(1...4, id: \.self) { i in
              Capsule().fill(i <= c.round ? c.color : muted.opacity(0.33)).frame(
                width: 15, height: 2)
            }
          }.padding(.bottom, 4).offset(x: -11).accessibilityHidden(true)
        }.shadow(color: .black.opacity(0.35), radius: 3, y: 1)
    }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom).padding(.bottom, 4)
  }
}

private struct Meter: View {
  let progress: Double
  let color: Color
  var body: some View {
    Canvas { ctx, size in
      let center = CGPoint(x: size.width / 2, y: 87)
      let radius: CGFloat = 78
      func point(_ i: Int, _ r: CGFloat) -> CGPoint {
        let a = (Double(i) * 4.6 + 132) * Double.pi / 180
        return CGPoint(x: center.x + r * cos(a), y: center.y + r * sin(a))
      }
      for i in 0...60 {
        let major = i % 5 == 0
        var tick = Path()
        tick.move(to: point(i, radius - (major ? 10 : 5)))
        tick.addLine(to: point(i, radius))
        let filled = Double(i) <= progress * 60
        ctx.stroke(
          tick, with: .color(filled ? color : muted.opacity(major ? 0.65 : 0.28)),
          lineWidth: major ? 2 : 1)
      }
      var arc = Path()
      arc.addArc(
        center: center, radius: radius + 5, startAngle: .degrees(132), endAngle: .degrees(408),
        clockwise: false)
      ctx.stroke(arc, with: .color(color.opacity(0.23)), lineWidth: 1)
      ctx.stroke(
        arc.trimmedPath(from: 0, to: max(0.005, progress)), with: .color(color),
        style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
      for side: CGFloat in [-1, 1] {
        for i in 0..<5 {
          let x = center.x + side * CGFloat(99 + i * 8)
          var bar = Path()
          bar.move(to: CGPoint(x: x - 1.6, y: 90))
          bar.addLine(to: CGPoint(x: x + 1.6, y: 84))
          ctx.stroke(bar, with: .color(color.opacity(0.5 - Double(i) * 0.085)), lineWidth: 2)
        }
      }
    }.frame(height: 149).accessibilityHidden(true)
  }
}

struct KeyStyle: ButtonStyle {
  var fill: Color? = nil
  var chosen = false
  func makeBody(configuration: Configuration) -> some View {
    configuration.label.font(.system(size: 13, weight: .semibold))
      .lineLimit(1).minimumScaleFactor(0.82)
      .foregroundColor(fill != nil ? baseColor : chosen ? accent : bright)
      .frame(maxWidth: .infinity, minHeight: fill != nil ? 37 : 32)
      .background(
        fill ?? (chosen ? accent.opacity(0.11) : surface), in: RoundedRectangle(cornerRadius: 9)
      )
      .overlay(
        RoundedRectangle(cornerRadius: 9).strokeBorder(
          chosen ? accent.opacity(0.65) : .white.opacity(0.08), lineWidth: 1)
      )
      .contentShape(Rectangle()).opacity(configuration.isPressed ? 0.6 : 1)
  }
}

struct Detail: View {
  @ObservedObject var c: Coach
  @State private var confirmStop = false
  var tabs: [String] {
    c.en ? ["Focus", "Practice", "Log", "Settings", "Chat"] : ["训练", "练习", "记录", "设置", "对话"]
  }
  var body: some View {
    VStack(spacing: 12) {
      HStack(spacing: 9) {
        Mark().frame(width: 21, height: 21)
        Text("HumanTrainer").font(.system(size: 16, weight: .bold)).tracking(-0.5)
        Spacer()
        Button {
          c.en.toggle()
        } label: {
          Text(c.en ? "中文" : "EN").font(mono(11, .bold)).foregroundColor(accent)
            .frame(width: 34, height: 21).background(
              accent.opacity(0.1), in: RoundedRectangle(cornerRadius: 5))
        }.help(c.en ? "切换为简体中文" : "Switch to English")
        Button {
          c.sound.toggle()
        } label: {
          Image(systemName: c.sound ? "speaker.wave.2.fill" : "speaker.slash.fill").frame(
            width: 22, height: 22)
        }.help(c.tr("提示音", "Sound")).accessibilityLabel(c.tr("提示音", "Sound"))
        Button {
          c.close?()
        } label: {
          Image(systemName: "xmark").frame(width: 18, height: 22)
        }
        .help(c.tr("收起", "Close")).accessibilityLabel(c.tr("收起", "Close"))
      }.buttonStyle(.plain)
      HStack(spacing: 0) {
        ForEach(0..<tabs.count, id: \.self) { i in
          Button {
            c.tab = i
            confirmStop = false
          } label: {
            Text(tabs[i]).font(.system(size: 12, weight: .semibold)).frame(
              maxWidth: .infinity, minHeight: 31
            )
            .foregroundColor(c.tab == i ? accent : muted).contentShape(Rectangle())
            .overlay(alignment: .bottom) {
              if c.tab == i {
                Capsule().fill(accent).frame(width: 36, height: 2).shadow(color: accent, radius: 5)
              }
            }
          }.buttonStyle(.plain)
        }
      }.background(alignment: .bottom) { Rectangle().fill(muted.opacity(0.18)).frame(height: 1) }
      switch c.tab {
      case 0: focus
      case 1: ScrollView { practice }.frame(height: 305)
      case 2: history
      case 4: ChatView(c: c, talk: c.talk)
      default: settings
      }
    }.frame(width: 294).padding(16)
      .background {
        ZStack {
          baseColor
          RadialGradient(
            colors: [c.color.opacity(0.09), .clear], center: .topLeading, startRadius: 0,
            endRadius: 280)
        }
      }
      .foregroundColor(bright).environment(\.colorScheme, .dark)
      .environment(\.locale, Locale(identifier: c.en ? "en_US" : "zh_CN")).tint(accent)
  }
  var focus: some View {
    VStack(spacing: 10) {
      HStack(spacing: 8) {
        Image(systemName: "scope").foregroundColor(c.color)
        if c.cycle.stage == .ready {
          TextField(
            c.tr("本轮的训练目标", "Set a goal for this session"),
            text: Binding(get: { c.cycle.target }, set: { c.cycle.target = String($0.prefix(90)) })
          )
          .textFieldStyle(.plain).onSubmit {
            c.toggle()
            c.close?()
          }
        } else {
          Text(c.goal(c.cycle.label)).lineLimit(1)
          Spacer()
        }
      }.font(.system(size: 13)).padding(10).background(
        surface, in: RoundedRectangle(cornerRadius: 9)
      )
      .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(.white.opacity(0.08)))
      ZStack {
        Meter(progress: c.progress, color: c.color)
        VStack(spacing: 4) {
          HStack(spacing: 5) {
            Circle().fill(c.color).frame(width: 5, height: 5).shadow(color: c.color, radius: 4)
            Text(c.caption).font(.system(size: 11, weight: .semibold))
          }.foregroundColor(c.color)
          Text(c.time).font(mono(c.time.count > 5 ? 34 : 41, .semibold)).tracking(-2)
            .foregroundColor(bright)
          Text(c.en ? "ROUND 0\(c.round) / 04" : "第 \(c.round) 轮 / 共 4 轮")
            .font(mono(10)).foregroundColor(muted)
        }.offset(y: 12)
      }
      if c.cycle.stage == .ready {
        HStack(spacing: 7) {
          ForEach([15, 25, 45], id: \.self) { n in
            Button(String(n) + c.tr(" 分钟", " min")) { c.cycle.focus = n }
              .buttonStyle(KeyStyle(chosen: c.cycle.focus == n))
          }
        }
      } else {
        HStack(spacing: 5) {
          ForEach(1...4, id: \.self) { n in
            Capsule().fill(n <= c.round ? c.color : surface).frame(height: 3)
          }
        }
      }
      HStack(spacing: 6) {
        Image(systemName: "waveform").foregroundColor(amber)
        Text(c.line).font(.system(size: 12)).foregroundColor(muted).lineLimit(2).fixedSize(
          horizontal: false, vertical: true)
      }.frame(minHeight: 19)
      if confirmStop && c.cycle.stage == .focus {
        Text(c.tr("保留时长，本轮不计入完成次数。", "Keep elapsed time without counting a full round.")).font(
          .caption)
        HStack {
          Button(c.tr("返回", "Back")) { confirmStop = false }
          Button(c.tr("确认结束", "End session")) {
            confirmStop = false
            c.finish()
          }
        }.buttonStyle(KeyStyle())
      } else {
        HStack(spacing: 8) {
          Button {
            c.toggle()
            c.close?()
          } label: {
            Label(c.action, systemImage: c.symbol)
          }.buttonStyle(KeyStyle(fill: c.color))
          if c.cycle.stage.isBreak {
            Button(c.tr("跳过休息", "Skip break")) { c.finish() }.buttonStyle(KeyStyle())
          } else if c.cycle.stage == .focus {
            Button(c.tr("提前结束", "End early")) { confirmStop = true }.buttonStyle(KeyStyle())
          } else {
            Button {
              c.crack()
            } label: {
              Label(c.tr("我要摸鱼", "Slack off"), systemImage: "cup.and.saucer")
            }
            .buttonStyle(KeyStyle()).frame(width: 110)
          }
        }
        if !c.cycle.paused && c.cycle.stage == .focus {
          Button(c.tr("我要摸鱼", "Slack off")) { c.crack() }.font(.caption).foregroundColor(muted)
            .buttonStyle(.plain)
        }
      }
    }.onChange(of: c.cycle.stage) { _ in confirmStop = false }
  }
  var practice: some View {
    VStack(alignment: .leading, spacing: 10) {
      Picker(c.tr("科目", "Subject"), selection: $c.topic) {
        ForEach(c.bank.keys.sorted(), id: \.self) { key in Text(c.subject(key)).tag(key) }
      }.onChange(of: c.topic) { _ in c.next() }
      if let q = c.quiz {
        Text(c.text(q.prompt, q.prompt)).font(.system(size: 13, weight: .medium)).lineSpacing(2)
          .fixedSize(horizontal: false, vertical: true)
        ForEach(Array(q.choices.enumerated()), id: \.offset) { i, choice in
          Button {
            c.grade(choice)
          } label: {
            HStack {
              Text(["A", "B", "C"][i]).font(mono(12, .bold)).foregroundColor(accent)
              Text(c.text(choice, q.prompt)).fixedSize(horizontal: false, vertical: true)
              Spacer()
              if c.selected != nil {
                if choice == q.answer {
                  Image(systemName: "checkmark.circle.fill").foregroundColor(green)
                } else if choice == c.selected {
                  Image(systemName: "xmark.circle.fill").foregroundColor(amber)
                }
              }
            }.padding(9).background(surface, in: RoundedRectangle(cornerRadius: 8))
          }.buttonStyle(.plain)
        }
        if let selected = c.selected {
          Text(
            (selected == q.answer ? c.tr("答对啦！", "Correct! ") : c.tr("再想一步。", "Try again. "))
              + c.text(q.reason, q.prompt)
          )
          .font(.callout).foregroundColor(muted).fixedSize(horizontal: false, vertical: true)
          Button(selected == q.answer ? c.tr("下一题", "Next question") : c.tr("重练这题", "Retry")) {
            c.next()
          }
          .buttonStyle(KeyStyle(fill: accent))
        }
      }
    }.onAppear { if c.quiz == nil { c.next() } }
  }
  var history: some View {
    let today = c.cycle.log.filter { Calendar.current.isDateInToday($0.at) }
    let count = today.filter(\.completed).count
    let minutes = today.reduce(0) { $0 + $1.seconds } / 60
    return VStack(alignment: .leading, spacing: 10) {
      HStack {
        Text(c.tr("今日训练", "Today")).font(.headline)
        Spacer()
        Text(
          c.tr(
            "完成 \(count) 轮 · \(minutes) 分钟",
            "\(count) \(count == 1 ? "round" : "rounds") · \(minutes) min")
        )
        .font(mono(12)).foregroundColor(accent)
      }
      if c.cycle.log.isEmpty {
        VStack(spacing: 12) {
          Image(systemName: "chart.bar.xaxis").font(.system(size: 30)).foregroundColor(accent)
          Text(
            c.tr("完成一轮专注或答题后，这里会显示记录。", "Finish a session or answer a question to see your log.")
          ).multilineTextAlignment(.center).foregroundColor(muted)
        }.frame(maxWidth: .infinity, minHeight: 150)
      } else {
        ScrollView {
          LazyVStack(alignment: .leading, spacing: 8) {
            ForEach(Array(c.cycle.log.indices.reversed()), id: \.self) { i in
              let r = c.cycle.log[i]
              VStack(alignment: .leading, spacing: 4) {
                HStack {
                  Text(r.question == nil ? c.goal(r.title) : c.subject(r.title)).lineLimit(1)
                  Spacer()
                  if r.completed {
                    Image(systemName: "checkmark.circle.fill").foregroundColor(accent)
                  }
                  Text(
                    r.question != nil
                      ? (r.passed ? c.tr("答对", "Correct") : c.tr("待重练", "Retry"))
                      : String(format: "%02d:%02d", r.seconds / 60, r.seconds % 60)
                  ).font(mono(11))
                }
                if let q = r.question { Text(c.text(q, q)).font(.caption).lineLimit(3) }
                Text(r.at, format: .dateTime.year().month().day().hour().minute()).font(.caption)
                  .foregroundColor(muted)
              }.padding(10).background(surface, in: RoundedRectangle(cornerRadius: 9))
            }
          }
        }.frame(height: 228)
      }
    }
  }
  private func durationRow(_ label: String, _ value: Binding<Int>, _ upper: Int) -> some View {
    HStack {
      Text(label)
      Spacer()
      Text(String(value.wrappedValue) + c.tr(" 分钟", " min")).font(mono(12, .semibold))
        .foregroundColor(accent)
      Stepper(label, value: value, in: 1...upper).labelsHidden()
    }
  }
  private func switchRow(_ label: String, isOn: Binding<Bool>) -> some View {
    HStack {
      Text(label)
      Spacer()
      Toggle(label, isOn: isOn).labelsHidden()
    }
  }
  var settings: some View {
    VStack(alignment: .leading, spacing: 8) {
      durationRow(c.tr("专注", "Focus"), $c.cycle.focus, 180)
      durationRow(c.tr("短休", "Short break"), $c.cycle.short, 60)
      durationRow(c.tr("长休", "Long break"), $c.cycle.long, 90)
      Text(c.tr("下阶段起生效，每 4 轮长休一次。", "Applies next phase. Long break every 4 rounds.")).font(
        .caption
      ).foregroundColor(muted)
      Divider()
      switchRow(c.tr("仅显示计时条", "Timer only"), isOn: $c.tiny)
      switchRow(c.tr("每 5 分钟抽查一次", "Check in every 5 minutes"), isOn: $c.checks)
      switchRow(c.tr("挥鞭特效", "Whip effects"), isOn: $c.effects)
      switchRow(c.tr("提示音", "Sound"), isOn: $c.sound)
      Text(c.tr("原设 ZipZipPipe · D-one MAX 非商用改绘", "ZipZipPipe · Noncommercial art by D-one MAX"))
        .font(.caption).foregroundColor(muted)
      Button(c.tr("退出 HumanTrainer", "Quit HumanTrainer")) { NSApp.terminate(nil) }.buttonStyle(
        KeyStyle())
    }.toggleStyle(.switch).controlSize(.small)
  }
}
