# معماری ارکستراسیون — LLM-Agent

این پروژه دو تا لایه داره که مکمل همن، نه رقیب:

1. **حالت ساده (Quick Mode)** — همون ایمیج ترکیبی `agent-cli-toolbox` (docker/agent-toolbox.Dockerfile) که با یک `docker run` مستقیم پوشه پروژه رو mount می‌کنه و هر CLI رو دستی داخلش صدا می‌زنی. مستندش در [README.md](README.md) هست.
2. **حالت ارکستراسیون (Orchestration Mode)** — همین موضوع این فایل: از [container-use](https://github.com/dagger/container-use) (Dagger, Go, Apache-2.0) روی همون ایمیج استفاده می‌کنیم تا هر session یک git branch واقعی + container ایزوله بگیره، من (یا هر MCP client دیگه) نقش Commander رو بازی کنم، و بین چند session/ایجنت handoff کنیم.

چون هیچ‌کدوم از بخش container-use تا الان روی ماشین واقعی تست نشده (طبق درخواستت، پیاده‌سازی بدون تست انجام شد)، یک چک‌لیست تست دستی هم در انتها هست.

## نکته مهم: مدل container-use با تصور اولیه‌مون یک فرق کلیدی داره

فکر اولیه این بود که هر ایجنت (Gemini، Codex، Kilo، ...) یک container/branch جدا و مستقل داشته باشه. اما container-use per-project فقط **یک** config مشترک داره (`base-image`, `secret`, `env`, ...) — نه یک ایمیج جدا به‌ازای هر ایجنت. یعنی:

- به‌جای ۴-۵ ایمیج جدا، یک **ایمیج ترکیبی** ساختیم ([docker/agent-toolbox.Dockerfile](docker/agent-toolbox.Dockerfile), تگ `agent-cli-toolbox`) که همه CLIها توش نصبن: gemini، opencode، kilo، aider، claude-code، codex، copilot، kiro.
- وقتی من (Claude Code، از طریق MCP) یا هر agent دیگه‌ای که به container-use وصله یک environment می‌سازه، اون environment یک container از همین ایمیج ترکیبی + یک git branch مخصوص خودشه.
- **من نقش Commander رو بازی می‌کنم**: داخل اون container، به‌جای اینکه خودم کد بنویسم، دستورات shell مثل `gemini -y -p "..."` یا `aider --message "..."` یا `opencode run ...` رو صدا می‌زنم. کار سنگین (تولید کد) رو اون CLI با API key رایگان/ارزون خودش انجام می‌ده؛ توکن من فقط صرف تصمیم‌گیری، دادن دستور، و ریویو diff می‌شه.
- برای **handoff واقعی بین چند environment** (نه فقط چند دستور داخل یک container)، از branch مکانیزم container-use استفاده می‌کنیم: هر session جدید از وضعیت فعلی branch شروع می‌شه، پس اگه اول branch یک environment قبلی رو checkout کنی و بعد session جدید بزنی، environment جدید از همون‌جا ادامه می‌ده.

## راه‌اندازی اولیه

```powershell
# ۱) کلیدها رو بساز (PROVIDERS.md) و در .env.agents بریز
Copy-Item .env.agents.example .env.agents
notepad .env.agents

# ۲) container-use رو نصب کن + ایمیج toolbox رو (از GHCR) pull کن + پروژه هدف رو وایر کن
.\scripts\setup-container-use.ps1 -ProjectPath "<path-to-your-project>" -Pull
# یا بدون -Pull تا لوکال build بشه (نیاز به Docker Desktop روشن)

# ۳) در هر شلی که Claude Code/MCP رو ازش اجرا می‌کنی (قبل از باز کردن Claude Code):
. .\scripts\load-env.ps1
```

بعد از این، داخل همون پروژه هدف، Claude Code (یا هر MCP client دیگه) به container-use وصله و می‌تونه environment بسازه.

## Cheat sheet دستورات (طبق مستندات رسمی container-use)

| دستور | کاربرد |
|---|---|
| `container-use list` | environmentهای فعال رو نشون می‌ده |
| `container-use log <env-id>` | تاریخچه commit/دستورات یک environment |
| `container-use diff <env-id>` | دیف تغییرات بدون checkout |
| `container-use checkout <env-id> [-b branch]` | branch اون environment رو لوکال می‌کنه |
| `container-use terminal <env-id>` | ورود مستقیم به container زنده (مثلاً برای لاگین دستی Kiro) |
| `container-use merge <env-id> [--delete]` | merge کردن branch به branch فعلی |
| `container-use apply <env-id> [--delete]` | مثل merge ولی برای commit message سفارشی |
| `container-use delete <env-id> [--all]` | حذف environment |
| `container-use watch` | نمایش زنده فعالیت‌ها |
| `container-use config ...` | تنظیم base-image / setup-command / install-command / env / secret / agent |

## الگوی Handoff (زنجیره shadow)

```
main
 └─ env-1 (gemini کاوش اولیه)         → checkpoint → checkout env-1
     └─ env-2 (aider پیاده‌سازی)      → checkpoint → checkout env-2
         └─ env-3 (opencode/groq تست) → checkpoint
                                         ↓
                              من (Commander) diff رو ریویو می‌کنم
                                         ↓
                         container-use merge env-3   →  main
```

اگه چند ایجنت **موازی** روی یک تسک رقابت کنن (نه زنجیره‌ای)، همه از `main` شروع می‌شن؛ من به‌عنوان Verifier با `container-use diff` هرکدوم رو چک می‌کنم و فقط بهترین رو `merge` می‌کنم.

## Build خودکار روی GitHub Actions

چون Docker Desktop همیشه لوکال روشن نیست، build واقعی ایمیج رو سپردیم به CI: [.github/workflows/build-image.yml](.github/workflows/build-image.yml) با هر push به `docker/**` ایمیج رو می‌سازه و به `ghcr.io/sahebi/agent-cli-toolbox` push می‌کنه (هم تگ `latest` هم تگ SHA کامیت). با `docker pull ghcr.io/sahebi/agent-cli-toolbox:latest` یا فلگ `-Pull` روی `setup-container-use.ps1` می‌تونی بدون build لوکال ازش استفاده کنی.

نکته: بار اول که این workflow پوش/اجرا بشه، پکیج ساخته‌شده روی GHCR ممکنه پیش‌فرض **private** باشه حتی اگه خود ریپو public باشه — برای اینکه `docker pull` بدون لاگین کار کنه، باید یک بار دستی از GitHub → پروفایل → Packages → agent-cli-toolbox → Package settings → visibility رو Public کنی.

## چیزهایی که باید موقع تست دستی چک کنی

چون این پیاده‌سازی بدون اجرای واقعی داکر انجام شد، این موارد **تایید نشده‌ست** و اولین جایی‌ان که باید نگاه کنی اگه چیزی کار نکرد:

1. **نصب روی ویندوز**: اسکریپت نصب container-use یک shell script (bash) هست؛ در `setup-container-use.ps1` از طریق Git Bash صداش می‌زنیم. اگه Git Bash نصب نباشه یا مسیر درست نباشه، دستی طبق https://container-use.com/quickstart نصب کن.
2. **دستور دقیق ثبت MCP برای Codex**: فقط برای Claude Code (`claude mcp add ...`) تایید شده. اگه Codex CLI هم می‌خوای به‌عنوان commander وصل بشه، دستور دقیقش رو از مستندات خود Codex CLI (بخش MCP) پیدا کن — حدس نزدم چون مطمئن نبودم.
3. **رفتار `container-use config secret set` وقتی مقدار env var خالیه**: اسکریپت فقط کلیدهای غیرخالی `.env.agents` رو ثبت می‌کنه؛ ولی رفتار خود container-use اگه بعداً یک secret ثبت‌شده در لحظه اجرا خالی باشه رو تست نکردم.
4. **سخت‌گیری امنیتی (read-only rootfs، cap-drop، محدودیت CPU/RAM)**: مستندات config که خوندم (`base-image`, `setup-command`, `install-command`, `env`, `secret`, `agent`) هیچ فیلدی برای این‌ها نشون نداد. یعنی سطح امنیتی سخت‌گیرانه‌ی compose.yml قبلی (در agent-sandbox) فعلاً این‌جا **تکرار نشده** — قبل از دادن تسک‌های حساس/untrusted بهش، این رو با `container-use config --help` چک کن و اگه معادلی نبود، برگردیم به مدل compose قدیمی برای اون سناریوها.
5. **نصب Kiro CLI داخل ایمیج**: نصب‌کننده‌اش نیاز به لاگین دستی (device-code) داره؛ بعد از بالا اومدن اولین environment، با `container-use terminal <env-id>` وارد شو و `kiro-cli login` رو دستی بزن.
6. **نام دقیق پکیج‌های npm**: `@openai/codex`، `@anthropic-ai/claude-code`، `@github/copilot` رو از نتایج جست‌وجوی رسمی npm تایید کردم؛ ولی build واقعی روی Debian bookworm تازه به GitHub Actions سپرده شده — بعد از اولین push، تب Actions ریپو رو چک کن ببین build سبز شده یا نه.
7. **رفتار `-Pull` وقتی پکیج GHCR هنوز public نشده**: اگه بار اول build/push هنوز visibility رو public نکرده باشی، `docker pull` بدون `docker login ghcr.io` با خطای authentication شکست می‌خوره — طبق بخش بالا (Build خودکار روی GitHub Actions) درستش کن.

## فایل‌های این پروژه تا الان

- [PROVIDERS.md](PROVIDERS.md) — چک‌لیست ثبت‌نام Providerها
- [.env.agents.example](.env.agents.example) — قالب کلیدها
- [docker/agent-toolbox.Dockerfile](docker/agent-toolbox.Dockerfile) — ایمیج ترکیبی همه CLIها
- [.github/workflows/build-image.yml](.github/workflows/build-image.yml) — build و push خودکار به GHCR
- [scripts/setup-container-use.ps1](scripts/setup-container-use.ps1) — نصب + build/pull + wire-up یک پروژه هدف
- [scripts/load-env.ps1](scripts/load-env.ps1) — لود `.env.agents` به شل فعلی
