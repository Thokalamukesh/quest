import path from "path";
import { readStoredText, writeStoredText } from "./persistent-storage";

const AI_SETTINGS_FILE = path.join(process.cwd(), "data", "qr-code", "ai-settings.json");
const AI_SETTINGS_KEY = "qr-code/ai-settings.json";

export const DEFAULT_GEMINI_MODEL = "gemini-2.5-flash";
export const FALLBACK_GEMINI_MODEL = "gemini-2.5-flash-lite";

interface StoredAiSettings {
  geminiApiKey?: string;
}

export type AiKeySource = "cms" | "env" | "none";

export interface AiKeyInfo {
  apiKey: string;
  source: AiKeySource;
  maskedKey: string;
  configured: boolean;
  model: string;
}

function readEnvGeminiKey(): string {
  return (
    process.env.GEMINI_API_KEY?.trim() ||
    process.env.GOOGLE_API_KEY?.trim() ||
    process.env.GOOGLE_GENAI_API_KEY?.trim() ||
    ""
  );
}

export function maskSecretKey(raw: string): string {
  const key = raw.trim();
  if (!key) return "";
  if (key.length <= 8) return `${key.slice(0, 2)}••••`;
  return `${key.slice(0, 4)}••••${key.slice(-4)}`;
}

export async function getGeminiKeyInfo(): Promise<AiKeyInfo> {
  const raw = await readStoredText(AI_SETTINGS_KEY, AI_SETTINGS_FILE);
  if (raw) {
    try {
      const parsed = JSON.parse(raw) as StoredAiSettings;
      const cmsKey = parsed.geminiApiKey?.trim() ?? "";
      if (cmsKey) {
        return {
          apiKey: cmsKey,
          source: "cms",
          maskedKey: maskSecretKey(cmsKey),
          configured: true,
          model: DEFAULT_GEMINI_MODEL,
        };
      }
    } catch {
      // Ignore malformed JSON and fall back to environment variable.
    }
  }

  const envKey = readEnvGeminiKey();
  if (envKey) {
    return {
      apiKey: envKey,
      source: "env",
      maskedKey: maskSecretKey(envKey),
      configured: true,
      model: DEFAULT_GEMINI_MODEL,
    };
  }

  return {
    apiKey: "",
    source: "none",
    maskedKey: "",
    configured: false,
    model: DEFAULT_GEMINI_MODEL,
  };
}

export async function saveGeminiApiKey(apiKey: string): Promise<AiKeyInfo> {
  const cleaned = apiKey.trim();
  await writeStoredText(
    AI_SETTINGS_KEY,
    AI_SETTINGS_FILE,
    JSON.stringify({ geminiApiKey: cleaned }),
  );
  return getGeminiKeyInfo();
}
