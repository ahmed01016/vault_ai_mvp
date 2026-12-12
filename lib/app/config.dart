/// Feature switches decided by what the cloud backend can do today.
library;

/// Phone-number sign-in stays hidden until an SMS sender exists.
///
/// Supabase's Phone provider will not switch on without real Twilio credentials
/// or a deployed Send SMS hook, so no one-time code can go out yet. The phone
/// screen, the OTP calls and the hook function are all in the repo; flipping
/// this to true is the only change needed once a sender is configured.
const bool kPhoneSignInEnabled = false;
