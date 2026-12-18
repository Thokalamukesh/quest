import { NextRequest, NextResponse } from "next/server";

export const dynamic = "force-dynamic";

function parseOrigin(raw: string | null | undefined): string | null {
  const first = (raw ?? "")
    .split(",")
    .map((item) => item.trim().replace(/\/+$/, ""))
    .find((item) => /^https?:\/\//i.test(item));
  if (!first) return null;
  try {
    return new URL(first).origin;
  } catch {
    return null;
  }
}

/** Return the public visitor web origin for printed park QR codes.
 * Prefers PUBLIC_SITE_URL / FLUTTER_WEB_ORIGIN, then a valid HTTPS request
 * Origin header from the deployed Flutter Web CMS, then Vercel's production host. */
export async function GET(request: NextRequest) {
  const configuredOrigin =
    parseOrigin(process.env.PUBLIC_SITE_URL) ??
    parseOrigin(process.env.FLUTTER_WEB_ORIGIN);
  if (configuredOrigin) {
    return NextResponse.json(
      { origin: configuredOrigin },
      { headers: { "Cache-Control": "no-store" } },
    );
  }

  const callerOrigin = parseOrigin(request.headers.get("origin"));
  if (callerOrigin && callerOrigin.startsWith("https://")) {
    return NextResponse.json(
      { origin: callerOrigin },
      { headers: { "Cache-Control": "no-store" } },
    );
  }

  const isVercel = process.env.VERCEL === "1" || request.headers.has("x-vercel-id");
  const productionHost = isVercel ? process.env.VERCEL_PROJECT_PRODUCTION_URL : undefined;
  if (isVercel && !productionHost) {
    return NextResponse.json(
      {
        error:
          "Vercel's production domain is unavailable. Set FLUTTER_WEB_ORIGIN or enable System Environment Variables in Project Settings, then redeploy.",
      },
      { status: 503, headers: { "Cache-Control": "no-store" } },
    );
  }
  const origin = productionHost
    ? new URL(`https://${productionHost}`).origin
    : request.nextUrl.origin;

  return NextResponse.json({ origin }, { headers: { "Cache-Control": "no-store" } });
}
