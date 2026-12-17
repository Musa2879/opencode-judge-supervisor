# Super-Judge (`opencode-plugin-judge-supervisor`)

> **Жёсткий контроль качества кода в OpenCode** — видимый в чате ИИ-судья, который не пропустит ни одного бага, пропуска тестов или нарушения правил проекта.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![OpenCode Plugin](https://img.shields.io/badge/OpenCode-Plugin-blue)](https://opencode.ai)
[![TypeScript](https://img.shields.io/badge/TypeScript-5.9-blue)](https://www.typescriptlang.org/)

---

## 🇷🇺 На русском

### Что это такое?

**Super-Judge** — это плагин для OpenCode, который встраивает **строгого read-only ИИ-судью (Kimi K3.1 Pro)** прямо в ваш чат. Судья работает по протоколу **Open Court**: все его вердикты, بريфинги и списки ошибок публикуются **в основном чате** — никаких скрытых фоновых проверок.

Плагин объединяет **4 практики в 1**:

| Компонент | Что делает |
|-----------|------------|
| 🎯 **Pre-Task Router** | Перед каждой задачей сканирует скиллы, MCP, плагины, CLI и назначает Исполнителю 1–5 обязательных инструментов |
| 🛡️ **Project Rules Guard** | Автоматически находит и передаёт Судье `AGENTS.md` / `CLAUDE.md` / `GEMINI.md` / `.cursorrules` — любое нарушение = FAIL |
| ✅ **Verification Gate** | Жёсткий контроль: если изменён код, но после этого нет успешного запуска тестов/линтера/сборки (`exitCode === 0`) — автоматический FAIL |
| ⚖️ **Ручной `/judge`** | Вызывайте `/judge` или `/judge проверь безопасность` — полный аудит репозитория с вердиктом PASS/FAIL |

### Архитектура: Dual-Judge (без fallback)

| Роль | Модель | Задача |
|------|--------|--------|
| **Исполнитель (Executor)** | Любая (настраивается в `opencode.json`) | Основная модель, пишет код |
| **Главный Судья (Tier List)** | `nvidia/moonshotai/kimi-k3.1-pro` | Выносит вердикт PASS/FAIL с классами дефектов |
| **Судья-Ошибок (Error List)** | `nvidia/nemotron-4-340b-instruct` | При FAIL выдаёт детальный bullet-list ошибок с файлами/строками |

### Установка (2 способа)

#### Способ 1: Автоматический скрипт (рекомендуется)
```bash
git clone https://github.com/<your-username>/opencode-judge-supervisor
cd opencode-judge-supervisor
./install.sh
```
Скрипт скопирует файлы в `~/.config/opencode/`, установит зависимости и покажет следующие шаги.

#### Способ 2: Ручная установка
```bash
# 1. Скопируйте файлы плагина
mkdir -p ~/.config/opencode/plugins/judge-supervisor
cp index.ts package.json ~/.config/opencode/plugins/judge-supervisor/

# 2. Агент-судья
mkdir -p ~/.config/opencode/agents
cp agents/judge.md ~/.config/opencode/agents/judge.md

# 3. Команда /judge
mkdir -p ~/.config/opencode/commands
cp commands/judge.md ~/.config/opencode/commands/judge.md

# 4. Зависимости
cd ~/.config/opencode/plugins/judge-supervisor
bun install  # или npm install / pnpm install
```

### Настройка `opencode.json`
Добавьте плагин и выберите модель Исполнителя:
```json
{
  "$schema": "https://opencode.ai",
  "snapshot": false,
  "model": "nvidia/nvidia/nemotron-3-ultra-550b-a55b",
  "plugins": [
    "file://<HOME>/.config/opencode/plugins/judge-supervisor"
  ]
}
```
> `<HOME>` — OpenCode сам подставит ваш домашний каталог.  
> `model` — **любая** модель для Исполнителя (Executor). Судьи (Kimi + Nemotron) жёстко заданы в плагине через константы `JUDGE_MODEL` / `ERROR_JUDGE_MODEL`.

### Смена моделей

| Что менять | Где |
|------------|-----|
| **Модель Исполнителя (Executor)** | `~/.config/opencode/opencode.json` → поле `"model"` |
| **Модель Главного Судьи (Kimi)** | `index.ts` → константа `JUDGE_MODEL` (строка 8) |
| **Модель Судьи-Ошибок (Nemotron)** | `index.ts` → константа `ERROR_JUDGE_MODEL` (строка 9) |
| **Модель Агента-судьи (read-only)** | `agents/judge.md` → поле `model:` (строка 7) + `opencode reload` |

### Требования
- **OpenCode** с поддержкой Plugin API v2 (`@opencode/plugin@2.0.12+`)
- **NVIDIA_API_KEY** в окружении (для Kimi K3.1 Pro и Nemotron 4 340B)
- `git`, `rg`, `fd`, `jq`, `bun`/`node` — для работы реестра и верификации

### Как это работает (живой диалог в чате)

**1. Pre-Task Brief** (перед стартом задачи):
```
⚖️ [СУДЬЯ (Kimi) -> ИСПОЛНИТЕЛЮ]: Для этой задачи обязательно используй плагины/MCP/скиллы: architect-planner, context7. Соблюдай правила проекта из AGENTS.md. Не делай вручную то, что умеют эти инструменты.
```

**2. Исполнитель работает** — все вызовы инструментов логируются.

**3. Post-Task Verdict** (после `session.idle`):
- **PASS**:
```
⚖️ [СУДЬЯ (Kimi) -> ИСПОЛНИТЕЛЮ]: Вердикт: PASS. Все требования, правила проекта и проверки выполнены чисто.
```
- **FAIL** (с авто-исправлением до 5 раундов):
```
⚖️ [СУДЬЯ (Kimi) -> ИСПОЛНИТЕЛЮ]: Вердикт: FAIL (Раунд 1/5). Обнаружены нарушения: 1) Verification Gate: изменён файл src/index.ts, но нет успешного запуска тестов. 2) Не использован назначенный скилл architect-planner. Немедленно исправь все пункты и подтверди тестами.

📋 [СУДЬЯ-ОШИБКИ (Nemotron) -> ИСПОЛНИТЕЛЮ]:
- Отсутствует запуск тестов после изменения src/index.ts
- Скилл architect-planner не был вызван
```

**4. Ручной аудит** — вызовите `/judge` или `/judge проверь безопасность`:
```
📋 [АУДИТ /judge] Полный аудит репозитория
Файлов изменено: 3 (src/index.ts, src/utils.ts, tests/...)
Правила проекта: AGENTS.md
Успешные проверки в журнале: vitest → exit 0; tsc → exit 0

⚖️ [СУДЬЯ (Kimi) -> ИСПОЛНИТЕЛЮ]: Вердикт: PASS. Все требования, правила проекта и проверки выполнены чисто.

📝 [СУДЬЯ (Kimi)]: Репозиторий в чистом состоянии, все тесты проходят, правил проекта не нарушено.
```

---

## 🇬🇧 In English

### What is it?

**Super-Judge** is an OpenCode plugin that embeds a **strict read-only AI Judge (Kimi K3.1 Pro)** directly into your chat. The Judge operates via the **Open Court Protocol**: all verdicts, briefings, and error lists are published **in the main chat** — no hidden background checks.

The plugin combines **4 practices in 1**:

| Component | What it does |
|-----------|--------------|
| 🎯 **Pre-Task Router** | Before each task, scans skills, MCP, plugins, CLI and assigns 1–5 mandatory tools to the Executor |
| 🛡️ **Project Rules Guard** | Auto-discovers `AGENTS.md` / `CLAUDE.md` / `GEMINI.md` / `.cursorrules` and passes to Judge — any violation = FAIL |
| ✅ **Verification Gate** | Zero tolerance: if code changed but no successful test/lint/build run (`exitCode === 0`) after last edit — automatic FAIL |
| ⚖️ **Manual `/judge`** | Run `/judge` or `/judge check security` — full repo audit with PASS/FAIL verdict |

### Architecture: Dual-Judge (no fallback)

| Role | Model | Task |
|------|-------|------|
| **Executor** | Any (configured in `opencode.json`) | Main model, writes code |
| **Chief Judge (Tier List)** | `nvidia/moonshotai/kimi-k3.1-pro` | Issues PASS/FAIL verdict with defect classes |
| **Error Judge (Error List)** | `nvidia/nemotron-4-340b-instruct` | On FAIL, outputs detailed bullet-list of errors with files/lines |

### Installation (2 ways)

#### Way 1: Auto-install script (recommended)
```bash
git clone https://github.com/<your-username>/opencode-judge-supervisor
cd opencode-judge-supervisor
./install.sh
```
Script copies files to `~/.config/opencode/`, installs deps, and prints next steps.

#### Way 2: Manual installation
```bash
# 1. Plugin files
mkdir -p ~/.config/opencode/plugins/judge-supervisor
cp index.ts package.json ~/.config/opencode/plugins/judge-supervisor/

# 2. Judge agent
mkdir -p ~/.config/opencode/agents
cp agents/judge.md ~/.config/opencode/agents/judge.md

# 3. /judge command
mkdir -p ~/.config/opencode/commands
cp commands/judge.md ~/.config/opencode/commands/judge.md

# 4. Dependencies
cd ~/.config/opencode/plugins/judge-supervisor
bun install  # or npm install / pnpm install
```

### Configure `opencode.json`
Add plugin and pick Executor model:
```json
{
  "$schema": "https://opencode.ai",
  "snapshot": false,
  "model": "nvidia/nvidia/nemotron-3-ultra-550b-a55b",
  "plugins": [
    "file://<HOME>/.config/opencode/plugins/judge-supervisor"
  ]
}
```
> `<HOME>` — OpenCode expands to your home directory.  
> `model` — **any** model for the Executor. Judges (Kimi + Nemotron) are hardcoded in plugin via `JUDGE_MODEL` / `ERROR_JUDGE_MODEL` constants.

### Switching Models

| What to change | Where |
|----------------|-------|
| **Executor model** | `~/.config/opencode/opencode.json` → `"model"` field |
| **Chief Judge (Kimi)** | `index.ts` → `JUDGE_MODEL` constant (line 8) |
| **Error Judge (Nemotron)** | `index.ts` → `ERROR_JUDGE_MODEL` constant (line 9) |
| **Judge Agent (read-only)** | `agents/judge.md` → `model:` field (line 7) + `opencode reload` |

### Requirements
- **OpenCode** with Plugin API v2 (`@opencode/plugin@2.0.12+`)
- **NVIDIA_API_KEY** in env (for Kimi K3.1 Pro and Nemotron 4 340B)
- `git`, `rg`, `fd`, `jq`, `bun`/`node` — for registry and verification

### How it works (live chat dialogue)

**1. Pre-Task Brief** (before task starts):
```
⚖️ [JUDGE (Kimi) -> EXECUTOR]: For this task you must use plugins/MCP/skills: architect-planner, context7. Follow project rules from AGENTS.md. Don't do manually what these tools can do.
```

**2. Executor works** — all tool calls logged.

**3. Post-Task Verdict** (after `session.idle`):
- **PASS**:
```
⚖️ [JUDGE (Kimi) -> EXECUTOR]: Verdict: PASS. All requirements, project rules and checks passed clean.
```
- **FAIL** (auto-remediation up to 5 rounds):
```
⚖️ [JUDGE (Kimi) -> EXECUTOR]: Verdict: FAIL (Round 1/5). Violations: 1) Verification Gate: src/index.ts changed but no successful test run. 2) Assigned skill architect-planner not used. Immediately fix all points and confirm with tests.

📋 [ERROR JUDGE (Nemotron) -> EXECUTOR]:
- No test run after modifying src/index.ts
- Skill architect-planner was not invoked
```

**4. Manual audit** — run `/judge` or `/judge check security`:
```
📋 [AUDIT /judge] Full repository audit
Files changed: 3 (src/index.ts, src/utils.ts, tests/...)
Project rules: AGENTS.md
Successful checks in journal: vitest → exit 0; tsc → exit 0

⚖️ [JUDGE (Kimi) -> EXECUTOR]: Verdict: PASS. All requirements, project rules and checks passed clean.

📝 [JUDGE (Kimi)]: Repository is clean, all tests pass, no project rule violations.
```

---

## 📁 Repository Structure

```
opencode-judge-supervisor/
├── index.ts              # Main plugin (V2 API, hooks: prompt, tool.execute.before/after, command.transform, event.subscribe)
├── package.json          # Dependencies (@opencode/plugin@2.0.12)
├── agents/
│   └── judge.md          # Read-only Judge agent (Kimi K3.1 Pro) — change model in frontmatter
├── commands/
│   └── judge.md          # Slash command /judge
├── opencode.example.json # Example config for users
├── install.sh            # One-click installer
├── .gitignore
├── LICENSE               # MIT
└── README.md             # This file
```

---

## 🔧 Development

```bash
# Type-check plugin
bunx tsc --noEmit --skipLibCheck --target es2022 --module esnext --moduleResolution bundler --strict index.ts

# Validate example config
jq empty opencode.example.json
```

---

## 📜 License

MIT — see [LICENSE](LICENSE).

---

## 🙏 Credits

Built for [OpenCode](https://opencode.ai) using the V2 Plugin API.  
Judge models: **Kimi K3.1 Pro** (Moonshot AI via NVIDIA) + **Nemotron 4 340B Instruct** (NVIDIA).