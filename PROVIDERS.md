# لیست ثبت‌نام Providerها

این فایل چک‌لیست ثبت‌نام حساب‌ها و گرفتن API key برای پروژه LLM-Agent است.
بعد از ساخت هر کلید، آن را داخل فایل `.env.agents` (نه `.env.agents.example`) قرار بده.

وضعیت هر ردیف را بعد از ثبت‌نام تیک بزن: `[ ]` → `[x]`

---

## ۱) پولی — ضروری

- [ ] **OpenAI** (برای Codex CLI)
  ثبت‌نام و ساخت کلید: https://platform.openai.com/api-keys
  نیاز به اتصال کارت/billing دارد. مدل پرداخت: pay-as-you-go.
  env var: `OPENAI_API_KEY`

- [ ] **Anthropic** (برای Claude Code CLI)
  ثبت‌نام و ساخت کلید: https://console.anthropic.com
  اشتراک Pro/Max برای اجرای headless در CLI کار نمی‌کند؛ فقط API key (pay-per-token).
  env var: `ANTHROPIC_API_KEY`

---

## ۲) رایگان مستقیم — اولویت اول

- [ ] **Google AI Studio (Gemini)**
  https://aistudio.google.com/apikey
  رایگان، سخاوتمند (تا ~30 RPM / 1500 RPD بسته به مدل).
  env var: `GEMINI_API_KEY`

- [ ] **Groq**
  https://console.groq.com/keys
  رایگان، سرعت بالا (Kimi K2 و دیگر مدل‌ها).
  env var: `GROQ_API_KEY`

- [ ] **OpenRouter**
  https://openrouter.ai/keys
  دروازه به ده‌ها مدل؛ مدل‌های با تگ `:free` رایگانند.
  env var: `OPENROUTER_API_KEY`

---

## ۳) دروازه به DeepSeek / Qwen / GLM (بدون دردسر KYC)

- [ ] **NVIDIA NIM**
  https://build.nvidia.com
  یک کلید → دسترسی به GLM، Nemotron و مدل‌های شبه Qwen/DeepSeek. فقط حساب NVIDIA لازم است.
  env var: `NVIDIA_API_KEY`

- [ ] **GitHub Models**
  https://github.com/marketplace/models
  با همان حساب GitHub؛ DeepSeek-V3، Llama، Mistral، Phi رایگان (rate-limited).
  env var: `GITHUB_TOKEN`

- [ ] **ModelScope** (Alibaba)
  https://modelscope.cn
  مدل‌های رسمی Qwen، ثبت‌نام ساده‌تر از DashScope مستقیم.
  env var: `MODELSCOPE_API_KEY`

- [ ] **DeepSeek** (مستقیم — اختیاری)
  https://platform.deepseek.com
  ارزان است نه رایگان دائمی؛ فقط در صورت نیاز به نسخه اصلی.
  env var: `DEEPSEEK_API_KEY`

- [ ] **Z.ai (GLM)** (مستقیم — اختیاری)
  https://z.ai یا https://open.bigmodel.cn
  GLM-4.5-Flash رایگان است ولی ثبت‌نام سخت‌تر؛ اول NVIDIA NIM را امتحان کن.
  env var: `ZAI_API_KEY`

---

## ۴) رایگان تکمیلی — اختیاری، فقط در صورت نیاز بعدی

- [ ] **Mistral AI** — https://console.mistral.ai — env var: `MISTRAL_API_KEY`
- [ ] **Cohere** — https://dashboard.cohere.com — env var: `COHERE_API_KEY`
- [ ] **Cerebras** — https://cloud.cerebras.ai — env var: `CEREBRAS_API_KEY`
- [ ] **SambaNova** — https://cloud.sambanova.ai — env var: `SAMBANOVA_API_KEY`
- [ ] **Ollama** (لوکال، بدون کلید) — https://ollama.com — بدون محدودیت، آفلاین

---

## ۵) موجود از پروژه قبلی (agent-sandbox)

- [ ] **Kiro (AWS)** — لاگین با AWS Builder ID / device-code — env var: `KIRO_API_KEY`
- [ ] **Kilo Code** — https://kilocode.ai — env var: `KILO_API_KEY`

---

## ترتیب پیشنهادی برای شروع

1. Google AI Studio (Gemini) — رایگان
2. Groq — رایگان
3. OpenRouter — رایگان
4. NVIDIA NIM — رایگان
5. OpenAI + Anthropic — پولی، فقط وقتی خواستی Codex/Claude Code را واقعاً تست کنی
