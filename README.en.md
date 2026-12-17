# HumanTrainer · A focus timer that puts the human in training

[简体中文](README.md) · [Download the web app](https://github.com/Kirakila7/HumanTrainer/archive/refs/heads/main.zip) · [Mac companion preview](https://github.com/Kirakila7/HumanTrainer/pull/2)

**You spent all that time learning how to prompt Claude. Now she prompts you.**

> **You**　Claude, could you help me write my thesis?<br>
> **Lady Claude**　Absolutely. I'll handle the “help” part. You handle the “write” part.<br>
> **System**　`25:00`　Fine-tuning the human.

HumanTrainer is an open-source, offline focus timer and study companion. Set one goal, submit what you finished for XP, or practice logic, physics and probability. Missed questions come back first. The web interface and exercises are in Simplified Chinese.

![HumanTrainer's focus timer and Lady Claude in the web app](docs/training.png)

We call it **RLHF**, Reinforcement Learning from **Her** Feedback. That's a joke. The actual training starts when you turn “write my thesis” into “write the first sentence of the abstract.” Choosing fonts can wait.

## Start a session

1. Unzip the [source archive](https://github.com/Kirakila7/HumanTrainer/archive/refs/heads/main.zip) and open **index.html**. No sign-up, API key or package installation needed.
2. Enter a goal under **本轮训练目标**. Pick 15, 25 or 45 minutes, or set a custom duration from 1 to 180 minutes. Choose **开始训练** to start. The web app leaves breaks up to you.
3. Keep the tab open. Submit your progress when you're done. For practice, choose **能力训练**, pick a subject, answer a question and read the explanation.

## Questions from the model being trained

**Can she tell when I get distracted?** Only if you volunteer a label by pressing **我要摸鱼** (“I want to slack off”). Reminders can also fire after a missed deadline or an optional check-in. The app doesn't inspect your screen or other apps. Disable sound and whip effects in settings. Wrong answers earn a review, never a whip.

**Where is my work saved?** Browser local storage holds drafts and training history. Use the same browser and file location, and export your log as JSON from **训练记录**. Clearing browser data can erase progress. The file and local server have separate saves.

**Do I need a Claude subscription?** No. The character uses scripted lines. Only custom AI exercises and feedback need a model. Run Node.js 20+ with a Chat Completions endpoint if you want them. For example, with a local model already running, start the app with

```sh
HT_ENDPOINT=http://127.0.0.1:11434/v1/chat/completions HT_MODEL=qwen3:8b npm start
```

Open the printed address. Remote endpoints require HTTPS. Supply any key through the server's `HT_API_KEY` environment variable. The provider receives your topic for generation and your topic, question and answer for grading. Costs and data retention depend on your provider.

**Is there a Mac app?** The [native macOS companion](https://github.com/Kirakila7/HumanTrainer/blob/3878559db16e3b7a8dd8dfde2cf45ad811c417dc/macos/README.md) adds automatic breaks, Chinese and English controls, speech bubbles and searchable notes. It's in [draft review](https://github.com/Kirakila7/HumanTrainer/pull/2). The main branch ZIP contains the web edition.

## License and credits

The [MIT license](LICENSE) covers code. The character artwork and screenshots containing it are for **noncommercial use only**. See the [art credits](assets/CREDITS.md) for ZipZipPipe's original design and the D-one MAX chibi adaptation. This independent fan project has no official affiliation with Anthropic or the original artist.
