# AI Feature Design — Ekub Hub Rules & Schedule Assistant

Ekub Hub includes an optional **AI Rules & Schedule Assistant** on the **Equb Details** screen (`lib/features/ai_summary/presentation/ai_rules_assistant_card.dart`). Members can read a local rules & schedule summary offline at any time, or tap **Summarize rules with AI** to request a plain-language summary through Ekub Hub's hosted Shelf server.

---

## 1. What is sent, and to whom?

Only when a signed-in active member taps **Summarize rules with AI** and confirms the consent dialog, the app sends **only** these non-sensitive group fields (`AiRulesInput.toJson()` in `lib/features/ai_summary/domain/ai_summary_models.dart`):

- Group `title`
- Group rules `description`
- `contributionAmount` (ETB) and `frequency` (`weekly` or `monthly`)
- `memberLimit`
- Current round `roundNumber`, `roundStatus`, and `roundDeadlineIso` (if a round exists)

**Who receives it:**
1. **Ekub Hub's hosted Shelf REST backend on Render** (`POST /equbs/{equbId}/ai-summary`, verified with the caller's Firebase ID token).
2. **Google's Gemini API** (`generativelanguage.googleapis.com`, model `gemini-2.5-flash-lite`), called server-side using the server-only `GEMINI_API_KEY`.

**Never sent:** member names, emails, phone numbers, Firebase UIDs, roster payment statuses, or member contribution notes. The Shelf server also validates an explicit allowlist and rejects forbidden PII keys (`400 pii_not_allowed`).

---

## 2. On device or cloud, and why?

**Cloud (via our Shelf backend proxy) with a local on-device fallback.**

| Factor | Choice & reasoning |
|---|---|
| **Privacy** | Group rules and cycle deadlines are non-personal group settings; all member PII stays off the request. |
| **App size & device support** | Bundling an on-device LLM would add hundreds of megabytes to the Android APK and perform unevenly on budget phones. |
| **Offline usability** | **Equb Details** always renders a deterministic local rules & schedule overview (`buildEqubAiSummary`) cached in Drift SQLite, so the screen remains fully usable offline. |
| **Secret protection** | Proxying through Shelf keeps `GEMINI_API_KEY` strictly on the server (never inside the APK). |

**What we give up:** AI-phrased summaries require an internet connection, incur network latency (including cold starts on Render's free tier), and depend on the third-party Gemini API remaining available.

---

## 3. What does it cost per month for 500 users?

**Assumptions (for 500 active Equb users):**
- Average usage: **1 summary per user per day** → `500 × 30 = 15,000` requests/month.
- Input tokens per request: ~**280 tokens** (system instruction ~130 tokens + group title/rules/schedule ~150 tokens).
- Output tokens per request: ~**160 tokens** (2–3 sentence summary + 2–4 concise bullet points in JSON).
- Monthly volume:
  - Input: `15,000 × 280 = 4,200,000` tokens (`4.2M` input tokens).
  - Output: `15,000 × 160 = 2,400,000` tokens (`2.4M` output tokens).

**Published pricing (`gemini-2.5-flash-lite`, checked on Google AI Gemini API pricing page `https://ai.google.dev/gemini-api/docs/pricing` on 29 Dec 2026):**
- Paid tier: **\$0.10 per 1M input tokens**, **\$0.40 per 1M output tokens** *(a rate-limited free tier is also available for development/testing)*.

**Estimated monthly cost at paid-tier rates:**
- Input: `4.2 × \$0.10 = \$0.42`
- Output: `2.4 × \$0.40 = \$0.96`
- **Total: ~\$1.38 / month for 500 users** (less than \$0.003 per user per month).

---

## 4. What does the user see when the model is slow, refuses, or returns something wrong?

In every failure case, the app **never crashes**, keeps the **local rules & schedule overview visible** underneath, and provides a **Try again** button:

- **Slow / timeout (client 15s timeout or server `504 ai_timeout`):** Shows an error card titled **"AI response timed out"** explaining *"The AI assistant took too long to respond. Keep reading the local summary below or try again."*
- **Refusal / safety block (`422 ai_refused`):** Shows **"AI declined this request"** explaining *"The AI assistant declined to summarize this group text. Check the local summary below instead."*
- **Unusable / malformed / empty answer (`502 ai_unusable_response` or client validation failure):** Discards the raw model output and shows **"AI response could not be used"** explaining *"The AI assistant returned an unusable answer, so it was not shown. Use the local summary below instead."*
- **Offline / unreachable (`SocketException` or cached snapshot mode):** When viewing a cached Equb offline, **Summarize rules with AI** is disabled with the notice *"Offline mode: showing local rules summary. Connect to the internet to request an AI summary."* If connectivity drops mid-request, shows **"Offline — showing local summary"**.

---

## 5. What are the exact words of the consent dialog?

Defined as constants in `lib/features/ai_summary/presentation/ai_rules_assistant_card.dart`:

- **Title:** `Send group rules for AI summary?`
- **Body:**
  > To generate a plain-language summary, Ekub Hub will send ONLY this group's title, rules description, contribution amount, cycle frequency, member limit, and current round schedule to the Ekub Hub server, which forwards it to Google's Gemini API.
  >
  > Member names, emails, phone numbers, user IDs, and contribution notes are NEVER sent. Do not put private personal details in the group description.
  >
  > The AI response is informational advice only and cannot approve contributions or run draws.
- **Buttons:** `Cancel` (closes the dialog and sends nothing) · `Send & summarize` (sends the allowlisted fields).

Every displayed AI summary also shows an inline **AI advice** badge and the disclosure line right beneath the text:
> `AI-generated advice only. Verify rules and deadlines with your Equb organizer.`

---

## 6. What will the feature never do without the user confirming?

- **Never sends group text automatically** on screen load — nothing leaves the phone until the user taps **Summarize rules with AI** and confirms the consent dialog.
- **Never acts on model output:** the assistant is strictly read-only informational advice. It can never edit Equb rules, submit or approve/reject contributions, execute a payout draw, change memberships, or move money.
