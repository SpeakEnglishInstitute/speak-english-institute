// Public browser configuration for Speak English Institute.
// The publishable key is designed for client-side use.
// Never place a database password, secret key, or service_role key in this file.
(function () {
  const SUPABASE_URL = "https://bsdxywbfaixevnpzbqvs.supabase.co";
  const SUPABASE_PUBLISHABLE_KEY = "sb_publishable__twRs30OxcN1mzsB2dlJxg_v4W2us_y";

  if (!window.supabase || typeof window.supabase.createClient !== "function") {
    console.error("Supabase JS did not load. Check the CDN script before supabase-client.js.");
    return;
  }

  window.speakSupabase = window.supabase.createClient(
    SUPABASE_URL,
    SUPABASE_PUBLISHABLE_KEY,
    {
      auth: {
        persistSession: true,
        autoRefreshToken: true,
        detectSessionInUrl: true
      }
    }
  );
})();
