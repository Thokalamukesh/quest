import { NextRequest, NextResponse } from "next/server";
import { genkit } from "genkit";
import { googleAI } from "@genkit-ai/google-genai";
import { isSuperadmin, sessionFromRequest } from "../../_lib/auth";
import {
  DEFAULT_GEMINI_MODEL,
  FALLBACK_GEMINI_MODEL,
  getGeminiKeyInfo,
  saveGeminiApiKey,
} from "../../_lib/ai-settings";

export const runtime = "nodejs";
export const dynamic = "force-dynamic";

export async function GET(req: NextRequest) {
  if (!isSuperadmin(await sessionFromRequest(req))) {
    return NextResponse.json(
      { ok: false, error: "Only a superadmin can view AI settings." },
      { status: 403 },
    );
  }
  const info = await getGeminiKeyInfo();
  return NextResponse.json(
    {
      ok: true,
      configured: info.configured,
      source: info.source,
      maskedKey: info.maskedKey,
      model: info.model,
    },
    { headers: { "Cache-Control": "no-store" } },
  );
}

export async function PUT(req: NextRequest) {
  if (!isSuperadmin(await sessionFromRequest(req))) {
    return NextResponse.json(
      { ok: false, error: "Only a superadmin can update AI settings." },
      { status: 403 },
    );
  }

  let body: { apiKey?: unknown };
  try {
    body = await req.json();
  } catch {
    return NextResponse.json({ ok: false, error: "Invalid request." }, { status: 400 });
  }

  const apiKey = typeof body.apiKey === "string" ? body.apiKey.trim() : "";
  if (apiKey.length > 512) {
    return NextResponse.json({ ok: false, error: "The API key is too long." }, { status: 400 });
  }

  try {
    const info = await saveGeminiApiKey(apiKey);
    return NextResponse.json({
      ok: true,
      configured: info.configured,
      source: info.source,
      maskedKey: info.maskedKey,
      model: info.model,
    });
  } catch (error) {
    const message = error instanceof Error ? error.message : "Could not save AI settings.";
    return NextResponse.json({ ok: false, error: message }, { status: 503 });
  }
}

export async function POST(req: NextRequest) {
  if (!isSuperadmin(await sessionFromRequest(req))) {
    return NextResponse.json(
      { ok: false, error: "Only a superadmin can test AI settings." },
      { status: 403 },
    );
  }

  const info = await getGeminiKeyInfo();
  if (!info.apiKey) {
    return NextResponse.json(
      {
        ok: false,
        error: "No Gemini API key is configured yet. Paste a key from Google AI Studio and click Save first.",
      },
      { status: 400 },
    );
  }

  const ai = genkit({ plugins: [googleAI({ apiKey: info.apiKey })] });
  const models = [DEFAULT_GEMINI_MODEL, FALLBACK_GEMINI_MODEL];
  let lastError = "Could not connect to Gemini API.";

  for (const modelName of models) {
    try {
      const response = await ai.generate({
        model: googleAI.model(modelName),
        prompt: "Reply in one playful 12-word sentence as Chiku, Wonderla's mascot, confirming live AI is ready!",
        config: { temperature: 0.7 },
      });
      return NextResponse.json({
        ok: true,
        model: modelName,
        reply: response.text?.trim() || "Chiku AI is live and ready!",
      });
    } catch (error) {
      lastError = error instanceof Error ? error.message : String(error);
    }
  }

  return NextResponse.json(
    { ok: false, error: `Gemini API test failed: ${lastError}` },
    { status: 502 },
  );
}
