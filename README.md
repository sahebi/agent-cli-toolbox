<p align="center">
  <img src="assets/logo.svg" width="120" height="120" alt="LLM-Agent logo" />
</p>

<h1 align="center">LLM-Agent</h1>
<p align="center"><b>Agent CLI Toolbox &amp; Orchestration</b></p>

<p align="center">
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-7C3AED.svg"></a>
  <img alt="Docker required" src="https://img.shields.io/badge/requires-Docker-4F46E5.svg">
  <a href="https://github.com/sahebi/agent-cli-toolbox/actions/workflows/build-image.yml"><img alt="Build and publish toolbox image" src="https://github.com/sahebi/agent-cli-toolbox/actions/workflows/build-image.yml/badge.svg"></a>
</p>

> Run popular AI coding agents side by side in one reproducible, isolated Docker environment — and orchestrate them across projects.

[فارسی](#فارسی) · [English](#english)

---

## English

**LLM-Agent** bundles the most useful headless/API-key-capable AI coding CLIs into a single Docker image, so you never install any of them directly on your host machine. Point it at any project folder, hand it a task, and let the agent burn its own (often free) tokens instead of yours.

There are two ways to use it — pick whichever fits the task:

| | Quick Mode | Orchestration Mode |
|---|---|---|
| What it is | Plain `docker run`, mount a folder, run one CLI by hand | [container-use](https://github.com/dagger/container-use)-powered: every session gets a real git branch + isolated container |
| Best for | One-off delegation, trying a CLI, quick fixes | Multi-agent collaboration, handoff between agents, review-before-merge workflows |
| Setup | This README | [ORCHESTRATION.md](ORCHESTRATION.md) |

### Included tools

| Tool | Command | Authentication |
| --- | --- | --- |
| [OpenAI Codex CLI](https://github.com/openai/codex) | `codex` | `OPENAI_API_KEY` |
| [Claude Code](https://docs.anthropic.com/en/docs/claude-code) | `claude` | `ANTHROPIC_API_KEY` |
| [Gemini CLI](https://github.com/google-gemini/gemini-cli) | `gemini` | `GEMINI_API_KEY` |
| [OpenCode](https://opencode.ai) | `opencode` | Provider-dependent (Groq, OpenRouter, NVIDIA NIM, ...) |
| [Kilo Code CLI](https://kilocode.ai) | `kilo` | `KILO_API_KEY` |
| [GitHub Copilot CLI](https://github.com/github/copilot-cli) | `copilot` | `GITHUB_TOKEN` / interactive login |
| [Aider](https://aider.chat) | `aider` | Provider-dependent |
| [Kiro CLI](https://kiro.dev) | `kiro-cli` | Interactive device login |

The image also includes Git, cURL, jq, ripgrep, Python 3, pip, and Node.js 22.

Full provider sign-up checklist and which free tiers to use: [PROVIDERS.md](PROVIDERS.md).

### Why use it?

- Keep AI-agent dependencies isolated from your operating system.
- Use the same environment across machines and projects.
- Compare multiple coding agents against the same codebase.
- Mix paid, free-tier, gateway, and local model providers.
- Rebuild deliberately when you want newer CLI releases.

### Requirements

- [Docker](https://docs.docker.com/get-docker/)
- Git
- At least one API key or supported interactive login (see [PROVIDERS.md](PROVIDERS.md))

### Quick start (Quick Mode)

1. Create your local credentials file:

   ```powershell
   Copy-Item .env.agents.example .env.agents
   ```

2. Add only the credentials you intend to use to `.env.agents`. See [PROVIDERS.md](PROVIDERS.md).

3. Build the toolbox image:

   ```powershell
   docker build -t agent-cli-toolbox -f docker/agent-toolbox.Dockerfile docker
   ```

4. Start a shell with your target project mounted at `/workspace` (run this from *that* project's folder, not from `LLM-Agent`):

   ```powershell
   docker run --rm -it `
     --env-file "<path-to-LLM-Agent>\.env.agents" `
     -v "${PWD}:/workspace" `
     agent-cli-toolbox
   ```

   macOS/Linux:

   ```bash
   docker run --rm -it \
     --env-file /path/to/LLM-Agent/.env.agents \
     -v "$(pwd):/workspace" \
     agent-cli-toolbox
   ```

5. Run the agent you want inside the container:

   ```bash
   codex
   # or: claude, gemini, opencode, kilo, copilot, aider, kiro-cli
   ```

### Skip the local build - pull the pre-built image

GitHub Actions builds this image on every push to `docker/` and publishes it to GitHub Container Registry (see [.github/workflows/build-image.yml](.github/workflows/build-image.yml)). If you don't want to build all 8 CLIs locally (or Docker Desktop just isn't running), pull it instead:

```powershell
docker pull ghcr.io/sahebi/agent-cli-toolbox:latest
docker run --rm -it `
  --env-file "<path-to-LLM-Agent>\.env.agents" `
  -v "${PWD}:/workspace" `
  ghcr.io/sahebi/agent-cli-toolbox:latest
```

Or wire it straight into Orchestration Mode with `-Pull` (see below) instead of building.

### Orchestration Mode (multiple agents, git-native handoff)

For letting several agents collaborate on the same project — one working from where another left off, reviewed and merged by a "commander" — see **[ORCHESTRATION.md](ORCHESTRATION.md)**. Short version:

```powershell
.\scripts\setup-container-use.ps1 -ProjectPath "<path-to-your-project>" -Pull
. .\scripts\load-env.ps1
```

(Drop `-Pull` to build the image locally instead of pulling it from GHCR.)

### Pinning tool versions

CLI packages use their latest release by default. For reproducible builds, override the relevant build arguments:

```powershell
docker build `
  --build-arg CODEX_VERSION=<version> `
  --build-arg CLAUDE_CODE_VERSION=<version> `
  --build-arg GEMINI_CLI_VERSION=<version> `
  --build-arg AIDER_VERSION=<version> `
  -t agent-cli-toolbox `
  -f docker/agent-toolbox.Dockerfile docker
```

Available arguments: `CODEX_VERSION`, `CLAUDE_CODE_VERSION`, `GEMINI_CLI_VERSION`, `KILO_VERSION`, `OPENCODE_VERSION`, `COPILOT_VERSION`, and `AIDER_VERSION`.

To intentionally fetch fresh releases, rebuild without Docker's cache:

```powershell
docker build --no-cache -t agent-cli-toolbox -f docker/agent-toolbox.Dockerfile docker
```

### Kiro authentication

Kiro uses an interactive device/browser login rather than a plain API key. Because `--rm` removes the container after exit, use a named container if you want its login state to persist:

```powershell
docker run -it --name agent-toolbox `
  --env-file "<path-to-LLM-Agent>\.env.agents" `
  -v "${PWD}:/workspace" `
  agent-cli-toolbox

kiro-cli login
```

Resume the same container later with:

```powershell
docker start -ai agent-toolbox
```

### Security notes

- Never commit `.env.agents`; it is excluded by `.gitignore`.
- Prefer short-lived, scoped tokens whenever a provider supports them.
- Do not pass credentials for providers you are not using.
- Review agent-generated changes before committing or pushing them.
- Mount only the project directory an agent genuinely needs — never your whole filesystem.

### Project structure

```text
.
├── .github/
│   └── workflows/
│       └── build-image.yml       # Builds + publishes the image to GHCR
├── assets/
│   └── logo.svg                  # Project logo
├── docker/
│   └── agent-toolbox.Dockerfile  # Unified agent image (all CLIs)
├── scripts/
│   ├── setup-container-use.ps1   # Wire up Orchestration Mode for a target project
│   └── load-env.ps1              # Load .env.agents into the current shell
├── .env.agents.example           # Credential template
├── PROVIDERS.md                  # Provider sign-up checklist
├── ORCHESTRATION.md              # Multi-agent, git-branch-native architecture
└── README.md
```

### Contributing

Issues and pull requests are welcome. When adding a new CLI, keep the image headless-friendly, document its authentication method, and provide a version build argument whenever practical.

### License

[MIT](LICENSE).

---

## فارسی

**LLM-Agent** محبوب‌ترین CLIهای هوش‌مصنوعی برنامه‌نویسی که با API key/headless کار می‌کنن رو داخل یک ایمیج Docker جمع می‌کنه — بدون نیاز به نصب هیچ‌کدوم روی سیستم خودت. کافیه اشاره‌اش کنی به هر پوشه پروژه، یک تسک بدی، و بذاری خود ایجنت توکن خودش (اغلب رایگان) رو مصرف کنه، نه توکن تو رو.

دو مدل استفاده داره — هرکدوم مناسب یک نیاز:

| | حالت ساده (Quick Mode) | حالت ارکستراسیون (Orchestration Mode) |
|---|---|---|
| چیه | `docker run` ساده، mount کردن یک پوشه، اجرای دستی یک CLI | مبتنی بر [container-use](https://github.com/dagger/container-use): هر session یک git branch واقعی + container ایزوله می‌گیره |
| برای چی خوبه | کارسپاری یک‌باره، امتحان یک CLI، رفع باگ سریع | همکاری چند ایجنت، دست‌به‌دست‌کردن کار، ریویو قبل از merge |
| راه‌اندازی | همین README | [ORCHESTRATION.md](ORCHESTRATION.md) |

### ابزارهای موجود

| ابزار | دستور اجرا | روش احراز هویت |
| --- | --- | --- |
| OpenAI Codex CLI | `codex` | `OPENAI_API_KEY` |
| Claude Code | `claude` | `ANTHROPIC_API_KEY` |
| Gemini CLI | `gemini` | `GEMINI_API_KEY` |
| OpenCode | `opencode` | وابسته به Provider (Groq، OpenRouter، NVIDIA NIM، ...) |
| Kilo Code CLI | `kilo` | `KILO_API_KEY` |
| GitHub Copilot CLI | `copilot` | `GITHUB_TOKEN` یا ورود تعاملی |
| Aider | `aider` | وابسته به Provider |
| Kiro CLI | `kiro-cli` | ورود تعاملی با Device Code |

ابزارهای Git، cURL، jq، ripgrep، Python 3، pip و Node.js 22 نیز داخل ایمیج نصب شده‌اند.

چک‌لیست کامل ثبت‌نام Providerها و اینکه کدوم رایگان‌ها اولویت دارن: [PROVIDERS.md](PROVIDERS.md).

### مزایا

- جدا نگه‌داشتن وابستگی‌های Agentها از سیستم‌عامل میزبان
- داشتن محیطی یکسان روی سیستم‌ها و پروژه‌های مختلف
- مقایسهٔ چند Agent روی یک codebase مشترک
- ترکیب Providerهای پولی، رایگان، واسط (aggregator) و مدل‌های محلی
- امکان تعیین نسخهٔ ابزارها برای buildهای قابل بازتولید

### پیش‌نیازها

- [Docker](https://docs.docker.com/get-docker/)
- Git
- حداقل یک API key یا حساب دارای ورود تعاملی پشتیبانی‌شده ([PROVIDERS.md](PROVIDERS.md))

### شروع سریع (Quick Mode)

۱. فایل تنظیمات محلی را بسازید:

```powershell
Copy-Item .env.agents.example .env.agents
```

۲. فقط کلیدهای موردنیازتان را در `.env.agents` وارد کنید ([PROVIDERS.md](PROVIDERS.md)).

۳. Docker image را بسازید:

```powershell
docker build -t agent-cli-toolbox -f docker/agent-toolbox.Dockerfile docker
```

۴. از داخل پوشهٔ پروژهٔ هدف (نه از داخل LLM-Agent)، آن پروژه را در مسیر `/workspace` به container متصل کنید:

```powershell
docker run --rm -it `
  --env-file "<path-to-LLM-Agent>\.env.agents" `
  -v "${PWD}:/workspace" `
  agent-cli-toolbox
```

۵. داخل container ابزار دلخواه را اجرا کنید:

```bash
codex
# یا: claude, gemini, opencode, kilo, copilot, aider, kiro-cli
```

### رد شدن از build محلی - pull کردن ایمیج آماده

GitHub Actions با هر push به `docker/` این ایمیج رو می‌سازه و توی GitHub Container Registry منتشر می‌کنه ([.github/workflows/build-image.yml](.github/workflows/build-image.yml)). اگه نمی‌خوای ۸ تا CLI رو لوکال بسازی (یا Docker Desktop بالا نیست)، مستقیم pull کن:

```powershell
docker pull ghcr.io/sahebi/agent-cli-toolbox:latest
docker run --rm -it `
  --env-file "<path-to-LLM-Agent>\.env.agents" `
  -v "${PWD}:/workspace" `
  ghcr.io/sahebi/agent-cli-toolbox:latest
```

یا با فلگ `-Pull` مستقیم توی حالت ارکستراسیون وصلش کن (پایین‌تر).

### حالت ارکستراسیون (چند ایجنت، handoff مبتنی بر git)

برای اینکه چند ایجنت روی یک پروژه با هم کار کنن — یکی از جایی که دیگری ول کرده ادامه بده، و یک «فرمانده» ریویو/merge کنه — به **[ORCHESTRATION.md](ORCHESTRATION.md)** نگاه کن. خلاصه:

```powershell
.\scripts\setup-container-use.ps1 -ProjectPath "<path-to-your-project>" -Pull
. .\scripts\load-env.ps1
```

(فلگ `-Pull` رو حذف کن اگه می‌خوای به‌جای pull از GHCR، لوکال build بشه.)

### تعیین نسخهٔ ابزارها

به‌صورت پیش‌فرض آخرین نسخهٔ CLIها نصب می‌شود. برای build قابل بازتولید، نسخه‌ها را با build argument مشخص کنید:

```powershell
docker build `
  --build-arg CODEX_VERSION=<version> `
  --build-arg CLAUDE_CODE_VERSION=<version> `
  --build-arg GEMINI_CLI_VERSION=<version> `
  --build-arg AIDER_VERSION=<version> `
  -t agent-cli-toolbox `
  -f docker/agent-toolbox.Dockerfile docker
```

آرگومان‌های موجود: `CODEX_VERSION`، `CLAUDE_CODE_VERSION`، `GEMINI_CLI_VERSION`، `KILO_VERSION`، `OPENCODE_VERSION`، `COPILOT_VERSION` و `AIDER_VERSION`.

برای دریافت عمدی نسخه‌های تازه، بدون cache بسازید:

```powershell
docker build --no-cache -t agent-cli-toolbox -f docker/agent-toolbox.Dockerfile docker
```

### ورود به Kiro

Kiro به‌جای API key معمولی از ورود تعاملی مرورگر/Device Code استفاده می‌کند. برای حفظ وضعیت ورود، container را با نام ثابت و بدون `--rm` اجرا کنید:

```powershell
docker run -it --name agent-toolbox `
  --env-file "<path-to-LLM-Agent>\.env.agents" `
  -v "${PWD}:/workspace" `
  agent-cli-toolbox

kiro-cli login
```

برای ورود دوباره به همان container:

```powershell
docker start -ai agent-toolbox
```

### نکات امنیتی

- فایل `.env.agents` را هرگز commit نکنید؛ این فایل در `.gitignore` قرار دارد.
- در صورت امکان از tokenهای محدود و کوتاه‌عمر استفاده کنید.
- کلید Providerهایی را که استفاده نمی‌کنید به container ندهید.
- تغییرات ایجادشده توسط Agent را پیش از commit یا push بازبینی کنید.
- فقط همان پوشهٔ پروژه‌ای را mount کنید که Agent واقعاً به آن نیاز دارد — هرگز کل فایل‌سیستم را.

### ساختار پروژه

```text
.
├── .github/
│   └── workflows/
│       └── build-image.yml       # build و انتشار خودکار ایمیج روی GHCR
├── assets/
│   └── logo.svg                  # لوگوی پروژه
├── docker/
│   └── agent-toolbox.Dockerfile  # ایمیج ترکیبی همه CLIها
├── scripts/
│   ├── setup-container-use.ps1   # راه‌اندازی حالت ارکستراسیون برای یک پروژه هدف
│   └── load-env.ps1              # لود .env.agents به شل فعلی
├── .env.agents.example           # قالب کلیدها
├── PROVIDERS.md                  # چک‌لیست ثبت‌نام Providerها
├── ORCHESTRATION.md              # معماری چندایجنتی مبتنی بر git branch
└── README.md
```

### مشارکت

Issue و Pull Request پذیرفته می‌شود. هنگام افزودن CLI جدید، امکان اجرای headless، روش احراز هویت و قابلیت تعیین نسخه در زمان build را مستند کنید.

### مجوز

[MIT](LICENSE).
