# Send SMS hook (WhatsApp-ready)

Supabase's Phone provider calls this endpoint whenever a one-time code has to be
delivered. Keeping delivery here means a WhatsApp sender can be attached later
without touching the Flutter app.

## State

Built, not deployed, not configured. The app's phone option is hidden behind
`kPhoneSignInEnabled` in `lib/app/config.dart` and stays false until this
endpoint is live and a sender exists.

## Why it is not live

Supabase will not enable the Phone provider without either real Twilio
credentials or a deployed Send SMS hook, and test phone numbers only work once
the provider is enabled. There is no free SMS sender today, so the whole path
stays off rather than half-working.

## To turn phone sign-in on

1. `supabase functions deploy send-sms-hook --no-verify-jwt`
2. Dashboard: Authentication > Hooks > Send SMS -> HTTPS, URL
   `https://<project-ref>.supabase.co/functions/v1/send-sms-hook`, copy the
   secret it shows.
3. `supabase secrets set HOOK_SECRET=... WHATSAPP_ACCESS_TOKEN=... WHATSAPP_PHONE_NUMBER_ID=... WHATSAPP_TEMPLATE_NAME=...`
4. Set `kPhoneSignInEnabled = true` and rebuild.
5. Without `HOOK_SECRET`, the function rejects all requests with 503. For authenticated requests, until the WhatsApp secrets exist the function answers 501 with
   `whatsapp_sender_not_configured`, so a missing sender can never look like a
   delivered code.
