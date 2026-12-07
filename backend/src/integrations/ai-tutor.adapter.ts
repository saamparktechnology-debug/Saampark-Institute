/**
 * Saampark Institute Private Limited — Modular Academic AI Tutor Adapter
 * Supports Google Gemini (`GEMINI_API_KEY`, default) with automatic retry & model fallback,
 * plus optional OpenAI (`OPENAI_API_KEY`).
 * Security: API keys are read strictly from backend environment variables and NEVER exposed to frontend.
 */

export interface AiChatTurn {
  role: "user" | "assistant";
  content: string;
}

export interface AiTutorAttachment {
  fileName: string;
  mimeType: string;
  base64Data: string;
}

export interface AskAiTutorInput {
  courseTitle?: string | null;
  subjectName?: string | null;
  history: AiChatTurn[];
  question: string;
  attachment?: AiTutorAttachment | null;
}

export interface AiTutorResult {
  provider: "GEMINI" | "OPENAI";
  model: string;
  answer: string;
  tokensUsed: number;
}

const ACADEMIC_TUTOR_SYSTEM_PROMPT = `You are the official Academic AI Tutor for Saampark Institute Private Limited.
Your role is to help students understand concepts deeply and solve academic doubts clearly.
Follow these strict rules:
1. Identify the Subject and Topic at the top when possible.
2. Explain concepts in simple, clear, student-friendly language.
3. Provide structured step-by-step solutions.
4. Clearly state and explain every formula used before substituting values.
5. Include a short worked example or intuition check when helpful.
6. Never fabricate facts, citations, or formulas. If a question is ambiguous, incomplete, or outside your certainty, state clearly what is uncertain and ask the student for clarification.`;

function cleanEnv(raw?: string): string {
  return (raw || "").trim().replace(/^["']+|["']+$/g, "");
}

function sleep(ms: number): Promise<void> {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

export class AiTutorAdapter {
  public getConfiguredProvider(): "GEMINI" | "OPENAI" {
    const preferred = cleanEnv(process.env.AI_PROVIDER).toUpperCase();
    if (preferred === "OPENAI" && this.getOpenAiApiKey()) return "OPENAI";
    return "GEMINI";
  }

  public getGeminiApiKey(): string {
    const key = cleanEnv(process.env.GEMINI_API_KEY);
    if (!key || key.includes("PLACEHOLDER") || key.includes("CHANGE_ME"))
      return "";
    return key;
  }

  public getOpenAiApiKey(): string {
    const key = cleanEnv(process.env.OPENAI_API_KEY);
    if (!key || key.includes("PLACEHOLDER") || key.includes("CHANGE_ME"))
      return "";
    return key;
  }

  public getMaxOutputTokens(): number {
    const parsed = Number(cleanEnv(process.env.AI_MAX_OUTPUT_TOKENS) || "1200");
    return Number.isFinite(parsed) && parsed >= 256 && parsed <= 4096
      ? parsed
      : 1200;
  }

  public isConfigured(): boolean {
    return Boolean(this.getGeminiApiKey() || this.getOpenAiApiKey());
  }

  public async askTutor(input: AskAiTutorInput): Promise<AiTutorResult> {
    const provider = this.getConfiguredProvider();
    if (provider === "OPENAI" && this.getOpenAiApiKey()) {
      return this.callOpenAi(input);
    }
    return this.callGeminiWithFallback(input);
  }

  private async callGeminiWithFallback(
    input: AskAiTutorInput,
  ): Promise<AiTutorResult> {
    const apiKey = this.getGeminiApiKey();
    if (!apiKey) {
      throw new Error(
        "AI_PROVIDER_NOT_CONFIGURED: Set GEMINI_API_KEY in backend/.env and restart the backend server to enable AI Doubt Solving.",
      );
    }

    const primaryModel =
      cleanEnv(process.env.GEMINI_MODEL) || "gemini-2.5-flash";
    const fallbackChain = Array.from(
      new Set([
        primaryModel,
        "gemini-2.5-flash-lite",
        "gemini-2.5-flash",
        "gemini-2.0-flash",
      ]),
    );

    const contextHeader = [
      input.courseTitle ? `Course: ${input.courseTitle}` : null,
      input.subjectName ? `Subject: ${input.subjectName}` : null,
    ]
      .filter(Boolean)
      .join(" | ");

    const contents: Array<{
      role: string;
      parts: Array<Record<string, unknown>>;
    }> = [];

    for (const turn of input.history.slice(-10)) {
      contents.push({
        role: turn.role === "assistant" ? "model" : "user",
        parts: [{ text: turn.content }],
      });
    }

    const currentParts: Array<Record<string, unknown>> = [
      {
        text: contextHeader
          ? `[${contextHeader}]\n\n${input.question}`
          : input.question,
      },
    ];

    if (input.attachment && input.attachment.base64Data) {
      const cleanBase64 = input.attachment.base64Data.includes(",")
        ? input.attachment.base64Data.split(",")[1]
        : input.attachment.base64Data;
      currentParts.push({
        inlineData: {
          mimeType: input.attachment.mimeType,
          data: cleanBase64,
        },
      });
    }

    contents.push({ role: "user", parts: currentParts });

    const requestBody = JSON.stringify({
      systemInstruction: {
        parts: [{ text: ACADEMIC_TUTOR_SYSTEM_PROMPT }],
      },
      contents,
      generationConfig: {
        temperature: 0.3,
        maxOutputTokens: this.getMaxOutputTokens(),
      },
    });

    let lastErrorMessage =
      "Gemini API temporarily unavailable. Please try again shortly.";

    for (const model of fallbackChain) {
      const endpoint = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(
        model,
      )}:generateContent?key=${encodeURIComponent(apiKey)}`;

      for (let attempt = 0; attempt < 2; attempt++) {
        const response = await fetch(endpoint, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: requestBody,
        });

        const rawText = await response.text();
        let parsed: {
          candidates?: Array<{
            content?: { parts?: Array<{ text?: string }> };
          }>;
          usageMetadata?: { totalTokenCount?: number };
          error?: { message?: string };
        } = {};

        try {
          parsed = JSON.parse(rawText);
        } catch {
          lastErrorMessage = `GEMINI_API_INVALID_RESPONSE: HTTP ${response.status}`;
          if (response.status >= 500) {
            await sleep(400 * (attempt + 1));
            continue;
          }
          break;
        }

        if (response.ok) {
          const answer =
            parsed.candidates?.[0]?.content?.parts
              ?.map((p) => p.text || "")
              .join("\n")
              .trim() || "";

          if (answer) {
            return {
              provider: "GEMINI",
              model,
              answer,
              tokensUsed: parsed.usageMetadata?.totalTokenCount || 0,
            };
          }
          lastErrorMessage =
            "GEMINI_EMPTY_RESPONSE: The AI tutor returned an empty response.";
          break;
        }

        lastErrorMessage = `GEMINI_API_ERROR: ${
          parsed.error?.message || `HTTP ${response.status} from Gemini API`
        }`;

        if (
          response.status === 503 ||
          response.status === 429 ||
          response.status >= 500
        ) {
          if (attempt === 0) {
            await sleep(600);
            continue;
          }
          break;
        }

        if (response.status === 404) {
          break;
        }

        throw new Error(lastErrorMessage);
      }
    }

    throw new Error(lastErrorMessage);
  }

  private async callOpenAi(input: AskAiTutorInput): Promise<AiTutorResult> {
    const apiKey = this.getOpenAiApiKey();
    if (!apiKey) {
      throw new Error(
        "AI_PROVIDER_NOT_CONFIGURED: Set OPENAI_API_KEY in backend/.env.",
      );
    }

    const model = cleanEnv(process.env.OPENAI_MODEL) || "gpt-4o-mini";
    const contextHeader = [
      input.courseTitle ? `Course: ${input.courseTitle}` : null,
      input.subjectName ? `Subject: ${input.subjectName}` : null,
    ]
      .filter(Boolean)
      .join(" | ");

    const messages: Array<{ role: string; content: string }> = [
      { role: "system", content: ACADEMIC_TUTOR_SYSTEM_PROMPT },
      ...input.history
        .slice(-10)
        .map((h) => ({ role: h.role, content: h.content })),
      {
        role: "user",
        content: contextHeader
          ? `[${contextHeader}]\n\n${input.question}`
          : input.question,
      },
    ];

    const response = await fetch("https://api.openai.com/v1/chat/completions", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${apiKey}`,
      },
      body: JSON.stringify({
        model,
        temperature: 0.3,
        max_tokens: this.getMaxOutputTokens(),
        messages,
      }),
    });

    const parsed = (await response.json()) as {
      choices?: Array<{ message?: { content?: string } }>;
      usage?: { total_tokens?: number };
      error?: { message?: string };
    };

    if (!response.ok) {
      throw new Error(
        `OPENAI_API_ERROR: ${parsed.error?.message || `HTTP ${response.status}`}`,
      );
    }

    const answer = parsed.choices?.[0]?.message?.content?.trim() || "";
    return {
      provider: "OPENAI",
      model,
      answer,
      tokensUsed: parsed.usage?.total_tokens || 0,
    };
  }
}

export const aiTutorAdapter = new AiTutorAdapter();
