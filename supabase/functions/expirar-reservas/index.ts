import { adminClient } from "../_shared/supabase.ts";
import { corsHeaders, fail, json, requireEnv } from "../_shared/http.ts";

function safeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return fail("METODO_NAO_PERMITIDO", "Use POST.", 405);

  const secret = requireEnv("CRON_SECRET");
  if (!secret) return fail("CRON_NAO_CONFIGURADO", "CRON_SECRET ausente.", 503);

  const received = req.headers.get("x-cron-secret") ?? "";
  if (!safeEqual(secret, received)) {
    return fail("SEM_PERMISSAO", "Segredo inválido.", 401);
  }

  try {
    const admin = adminClient();
    const { data, error } = await admin.rpc("expirar_reservas_pendentes");
    if (error) throw error;
    return json({ ok: true, pedidos_expirados: data ?? 0 });
  } catch (error) {
    console.error("expirar_reservas_error", error instanceof Error ? error.message : String(error));
    return fail("ERRO_INTERNO", "Falha ao expirar reservas.", 500);
  }
});
