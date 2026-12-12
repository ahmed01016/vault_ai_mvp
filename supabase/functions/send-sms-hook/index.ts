// Supabase "Send SMS" auth hook.
//
// The app never talks to a WhatsApp sender directly: Supabase calls this
// endpoint whenever a one-time code has to go out, and this function is the one
// place that knows how to deliver it. Swapping senders later means editing this
// file only.
//
// STATUS: built, NOT deployed and NOT configured. The Phone provider stays off
// until this endpoint exists and a WhatsApp Business sender is attached to it,
// which is why kPhoneSignInEnabled in the app is false.
//
// Deploy:  supabase functions deploy send-sms-hook --no-verify-jwt
// Then in the dashboard: Authentication > Hooks > Send SMS -> HTTPS, point it at
//   https://<project-ref>.supabase.co/functions/v1/send-sms-hook
// and copy the generated secret into HOOK_SECRET.
//
// Required secrets once a sender exists:
//   HOOK_SECRET                 (from the dashboard hook page, starts with "v1,whsec_")
//   WHATSAPP_ACCESS_TOKEN       (Meta system-user token)
//   WHATSAPP_PHONE_NUMBER_ID    (sender number id)
//   WHATSAPP_TEMPLATE_NAME      (approved authentication template)
//   WHATSAPP_TEMPLATE_LANG      (defaults to "ar")
//
// Without those it answers 501 and says why, so a missing sender can never look
// like a delivered code.

const encoder = new TextEncoder();

function base64ToBytes(value: string): Uint8Array {
  const binary = atob(value);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i += 1) bytes[i] = binary.charCodeAt(i);
  return bytes;
}

function bytesToBase64(bytes: Uint8Array): string {
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary);
}

// Verifies the standardwebhooks signature Supabase signs hook calls with.
async function signatureOk(
  secret: string,
  id: string | null,
  timestamp: string | null,
  signatureHeader: string | null,
  body: string,
): Promise<boolean> {
  if (!id || !timestamp || !signatureHeader) return false;
  const seconds = Number(timestamp);
  if (!Number.isFinite(seconds)) return false;
  if (Math.abs(Date.now() / 1000 - seconds) > 300) return false;

  const keyBytes = base64ToBytes(secret.replace(/^v1,/, "").replace(/^whsec_/, ""));
  const key = await crypto.subtle.importKey(
    "raw",
    keyBytes,
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const mac = await crypto.subtle.sign(
    "HMAC",
    key,
    encoder.encode(`${id}.${timestamp}.${body}`),
  );
  const expected = bytesToBase64(new Uint8Array(mac));

  return signatureHeader
    .split(" ")
    .map((part) => part.trim())
    .filter((part) => part.startsWith("v1,"))
    .some((part) => part.slice(3) === expected);
}

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") {
    return new Response(JSON.stringify({ error: "method not allowed" }), {
      status: 405,
      headers: { "content-type": "application/json" },
    });
  }

  const body = await req.text();
  const hookSecret = Deno.env.get("HOOK_SECRET");

  if (hookSecret) {
    const ok = await signatureOk(
      hookSecret,
      req.headers.get("webhook-id"),
      req.headers.get("webhook-timestamp"),
      req.headers.get("webhook-signature"),
      body,
    );
    if (!ok) {
      return new Response(JSON.stringify({ error: "bad signature" }), {
        status: 401,
        headers: { "content-type": "application/json" },
      });
    }
  }

  let payload: { user?: { phone?: string }; sms?: { otp?: string } } = {};
  try {
    payload = JSON.parse(body);
  } catch {
    return new Response(JSON.stringify({ error: "invalid json" }), {
      status: 400,
      headers: { "content-type": "application/json" },
    });
  }

  const to = payload.user?.phone;
  const otp = payload.sms?.otp;
  if (!to || !otp) {
    return new Response(JSON.stringify({ error: "missing phone or otp" }), {
      status: 400,
      headers: { "content-type": "application/json" },
    });
  }

  const token = Deno.env.get("WHATSAPP_ACCESS_TOKEN");
  const phoneId = Deno.env.get("WHATSAPP_PHONE_NUMBER_ID");
  const template = Deno.env.get("WHATSAPP_TEMPLATE_NAME");
  const lang = Deno.env.get("WHATSAPP_TEMPLATE_LANG") ?? "ar";

  if (!token || !phoneId || !template) {
    return new Response(
      JSON.stringify({
        error: "whatsapp_sender_not_configured",
        detail:
          "Set WHATSAPP_ACCESS_TOKEN, WHATSAPP_PHONE_NUMBER_ID and WHATSAPP_TEMPLATE_NAME before enabling phone sign-in.",
      }),
      { status: 501, headers: { "content-type": "application/json" } },
    );
  }

  const response = await fetch(
    `https://graph.facebook.com/v20.0/${phoneId}/messages`,
    {
      method: "POST",
      headers: {
        authorization: `Bearer ${token}`,
        "content-type": "application/json",
      },
      body: JSON.stringify({
        messaging_product: "whatsapp",
        to: to.replace(/^\+/, ""),
        type: "template",
        template: {
          name: template,
          language: { code: lang },
          components: [
            { type: "body", parameters: [{ type: "text", text: otp }] },
            {
              type: "button",
              sub_type: "url",
              index: "0",
              parameters: [{ type: "text", text: otp }],
            },
          ],
        },
      }),
    },
  );

  if (!response.ok) {
    const detail = await response.text();
    console.error("whatsapp send failed", response.status, detail);
    return new Response(JSON.stringify({ error: "send_failed", status: response.status }), {
      status: 502,
      headers: { "content-type": "application/json" },
    });
  }

  return new Response(JSON.stringify({ ok: true }), {
    status: 200,
    headers: { "content-type": "application/json" },
  });
});
