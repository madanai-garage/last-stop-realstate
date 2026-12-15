import { createClient } from "@supabase/supabase-js";
import { requireSupabasePublicEnv } from "./env";

/**
 * Server-only privileged Supabase client using the service role key.
 * NEVER import this in Client Components.
 */
export function createSupabaseAdminClient() {
  const { url } = requireSupabasePublicEnv();
  const serviceKey = process.env.SUPABASE_SERVICE_ROLE_KEY?.trim();

  if (!serviceKey || serviceKey.includes("your-service-role-key")) {
    throw new Error("Missing SUPABASE_SERVICE_ROLE_KEY in server environment.");
  }

  return createClient(url, serviceKey, {
    auth: {
      autoRefreshToken: false,
      persistSession: false,
    },
  });
}
