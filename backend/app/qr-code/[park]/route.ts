import { NextRequest, NextResponse } from "next/server";

export const runtime = "nodejs";
export const dynamic = "force-dynamic";

function resolveFrontendOrigin(): string | null {
  const candidates = [
    process.env.PUBLIC_SITE_URL ?? "",
    process.env.FLUTTER_WEB_ORIGIN ?? "",
  ];
  for (const raw of candidates) {
    const first = raw
      .split(",")
      .map((item) => item.trim().replace(/\/+$/, ""))
      .find((item) => /^https?:\/\//i.test(item));
    if (first) {
      try {
        return new URL(first).origin;
      } catch {
        // Ignore invalid origin string.
      }
    }
  }
  return null;
}

type Ctx = { params: Promise<{ park: string }> };

export async function GET(req: NextRequest, { params }: Ctx) {
  const { park } = await params;
  const safePark = (park ?? "").trim().toLowerCase();
  const frontendOrigin = resolveFrontendOrigin();

  if (frontendOrigin && /^[a-z0-9-]+$/.test(safePark)) {
    const target = new URL(`/qr-code/${safePark}`, frontendOrigin);
    req.nextUrl.searchParams.forEach((value, key) => {
      target.searchParams.set(key, value);
    });
    return NextResponse.redirect(target, 307);
  }

  const html = `<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Wonderla Park QR Guide</title>
  <style>
    body { margin: 0; min-height: 100vh; display: flex; align-items: center; justify-content: center; padding: 24px; background: #0C1D3F; color: #fff; font-family: system-ui, sans-serif; }
    .box { max-width: 460px; background: #fff; color: #22304A; border-radius: 20px; padding: 24px; }
    h1 { margin: 0 0 8px; font-size: 20px; }
    p { margin: 0 0 12px; font-size: 14px; line-height: 1.5; color: #52607A; }
    code { background: #EEF1FC; color: #334DCF; padding: 2px 6px; border-radius: 6px; }
  </style>
</head>
<body>
  <div class="box">
    <h1>Wonderla Visitor App Redirect Not Configured</h1>
    <p>This QR link hit the backend API server for <code>/qr-code/${safePark.replace(/[^a-z0-9-]/g, "")}</code>.</p>
    <p>Set <code>FLUTTER_WEB_ORIGIN</code> in your backend Vercel project Environment Variables to your Flutter web URL (for example <code>https://your-visitor-app.vercel.app</code>) so QR scans redirect straight to this park.</p>
  </div>
</body>
</html>`;

  return new NextResponse(html, {
    status: 200,
    headers: { "Content-Type": "text/html; charset=utf-8", "Cache-Control": "no-store" },
  });
}
