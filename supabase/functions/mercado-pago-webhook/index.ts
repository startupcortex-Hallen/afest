import { adminClient } from "../_shared/supabase.ts";
import { corsHeaders, fail, json, requireEnv } from "../_shared/http.ts";

const MP_API = "https://api.mercadopago.com";

async function hmacHex(secret: string, message: string): Promise<string> {
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(message));
  return [...new Uint8Array(signature)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

function safeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

function sanitizePayment(payment: Record<string, unknown>) {
  return {
    id: payment.id,
    status: payment.status,
    status_detail: payment.status_detail,
    payment_method_id: payment.payment_method_id,
    payment_type_id: payment.payment_type_id,
    transaction_amount: payment.transaction_amount,
    date_approved: payment.date_approved,
    date_created: payment.date_created,
    external_reference: payment.external_reference,
  };
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return fail("METODO_NAO_PERMITIDO", "Use POST.", 405);

  try {
    const secret = requireEnv("MERCADO_PAGO_WEBHOOK_SECRET");
    const mpToken = requireEnv("MERCADO_PAGO_ACCESS_TOKEN");
    if (!secret || !mpToken) {
      console.error("webhook_nao_configurado");
      return fail("WEBHOOK_NAO_CONFIGURADO", "Webhook sem assinatura configurada.", 503);
    }

    const url = new URL(req.url);
    const rawBody = await req.text();
    let body: Record<string, unknown> = {};
    try {
      body = rawBody ? JSON.parse(rawBody) : {};
    } catch {
      return fail("JSON_INVALIDO", "Corpo inválido.", 400);
    }

    const dataObj = (body.data ?? {}) as Record<string, unknown>;
    const paymentId = String(url.searchParams.get("data.id") ?? dataObj.id ?? "");
    const type = String(url.searchParams.get("type") ?? body.type ?? "");
    if (!paymentId) return fail("DATA_ID_AUSENTE", "Notificação sem data.id.", 422);
    if (type && type !== "payment") return json({ ignorado: true, motivo: "tipo_nao_suportado" });

    const signatureHeader = req.headers.get("x-signature") ?? "";
    const requestId = req.headers.get("x-request-id") ?? "";
    const parts = Object.fromEntries(
      signatureHeader.split(",").map((part) => {
        const [k, ...rest] = part.trim().split("=");
        return [k, rest.join("=")];
      }),
    );
    const ts = parts.ts;
    const v1 = parts.v1;
    if (!ts || !v1) return fail("ASSINATURA_AUSENTE", "Assinatura ausente.", 401);

    const manifest = `id:${paymentId};request-id:${requestId};ts:${ts};`;
    const expected = await hmacHex(secret, manifest);
    if (!safeEqual(expected, v1)) {
      console.error("webhook_assinatura_invalida", { paymentId, requestId, ts });
      return fail("ASSINATURA_INVALIDA", "Assinatura inválida.", 401);
    }

    // Nunca confia no corpo: consulta o pagamento diretamente no provedor.
    const response = await fetch(`${MP_API}/v1/payments/${encodeURIComponent(paymentId)}`, {
      headers: { Authorization: `Bearer ${mpToken}` },
    });
    if (!response.ok) {
      console.error("webhook_payment_fetch_error", response.status);
      return fail("PAGAMENTO_NAO_CONSULTADO", "Não foi possível consultar o pagamento.", 502);
    }

    const payment = (await response.json()) as Record<string, unknown>;
    const pedidoId = String(payment.external_reference ?? "");
    if (!pedidoId) {
      console.error("webhook_sem_external_reference", paymentId);
      return json({ ignorado: true, motivo: "sem_external_reference" });
    }

    const status = String(payment.status ?? "");
    const metodo = payment.payment_method_id === "pix" ? "pix" : "cartao";
    const valor = Number(payment.transaction_amount ?? 0);
    const admin = adminClient();
    const transacaoId = String(payment.id ?? paymentId);

    if (status === "approved") {
      const { data, error } = await admin.rpc("confirmar_pagamento", {
        p_pedido_id: pedidoId,
        p_provedor: "mercadopago",
        p_transacao_id: transacaoId,
        p_valor: valor,
        p_metodo: metodo,
        p_payload: sanitizePayment(payment),
      });
      if (error) {
        console.error("confirmar_pagamento_error", error.message);
        return fail("CONFIRMACAO_FALHOU", error.message, 500);
      }
      return json({ recebido: true, resultado: data });
    }

    if (["rejected", "cancelled", "refunded", "charged_back"].includes(status)) {
      const { data, error } = await admin.rpc("recusar_pagamento", {
        p_pedido_id: pedidoId,
        p_provedor: "mercadopago",
        p_transacao_id: transacaoId,
        p_status: status,
        p_payload: sanitizePayment(payment),
      });
      if (error) {
        console.error("recusar_pagamento_error", error.message);
        return fail("RECUSA_FALHOU", error.message, 500);
      }
      return json({ recebido: true, resultado: data });
    }

    // Pendente / em análise: mantém o pagamento registrado sem emitir ingressos.
    await admin.from("pagamentos").upsert(
      {
        pedido_id: pedidoId,
        provedor: "mercadopago",
        transacao_id: transacaoId,
        valor,
        metodo,
        status: status === "in_process" || status === "authorized" ? "em_analise" : "pendente",
        payload: sanitizePayment(payment),
      },
      { onConflict: "provedor,transacao_id" },
    );

    return json({ recebido: true, status });
  } catch (error) {
    console.error("webhook_error", error instanceof Error ? error.message : String(error));
    return fail("ERRO_INTERNO", "Falha ao processar webhook.", 500);
  }
});
