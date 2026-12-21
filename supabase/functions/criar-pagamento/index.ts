import { anonClient, adminClient, publicFunctionUrl } from "../_shared/supabase.ts";
import { corsHeaders, fail, json, requireEnv } from "../_shared/http.ts";

type Body = {
  pedido_id?: string;
  metodo?: "pix" | "cartao";
};

type Pedido = {
  id: string;
  usuario_id: string;
  evento_id: string;
  valor_total: number;
  status: string;
  metodo_pagamento: string;
  expira_em: string;
};

type Item = {
  quantidade: number;
  preco_unitario: number;
  subtotal: number;
  ingressos_tipos: { nome: string } | { nome: string }[] | null;
};

const MP_API = "https://api.mercadopago.com";

function nomeTipo(item: Item): string {
  const rel = item.ingressos_tipos;
  if (Array.isArray(rel)) return rel[0]?.nome ?? "Ingresso";
  return rel?.nome ?? "Ingresso";
}

function mapPaymentStatus(status: string): string {
  switch (status) {
    case "approved":
      return "aprovado";
    case "rejected":
    case "cancelled":
      return "recusado";
    case "refunded":
    case "charged_back":
      return "estornado";
    case "expired":
      return "expirado";
    case "in_process":
    case "authorized":
      return "em_analise";
    default:
      return "pendente";
  }
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return fail("METODO_NAO_PERMITIDO", "Use POST.", 405);

  try {
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) return fail("NAO_AUTENTICADO", "Sessão ausente.", 401);

    const userClient = anonClient();
    const token = authHeader.replace(/^Bearer\s+/i, "");
    const { data: userData, error: userError } = await userClient.auth.getUser(token);
    if (userError || !userData.user) {
      return fail("NAO_AUTENTICADO", "Sessão inválida.", 401);
    }

    const body = (await req.json()) as Body;
    const pedidoId = body.pedido_id;
    const metodo = body.metodo;
    if (!pedidoId || (metodo !== "pix" && metodo !== "cartao")) {
      return fail("DADOS_INVALIDOS", "Informe pedido_id e metodo (pix|cartao).", 422);
    }

    const mpToken = requireEnv("MERCADO_PAGO_ACCESS_TOKEN");
    if (!mpToken) {
      return fail(
        "GATEWAY_NAO_CONFIGURADO",
        "O gateway de pagamento ainda não foi configurado neste ambiente.",
        503,
      );
    }

    const admin = adminClient();
    const { data: pedidoData, error: pedidoError } = await admin
      .from("pedidos")
      .select("id,usuario_id,evento_id,valor_total,status,metodo_pagamento,expira_em")
      .eq("id", pedidoId)
      .maybeSingle();

    if (pedidoError) throw pedidoError;
    if (!pedidoData) return fail("PEDIDO_NAO_ENCONTRADO", "Pedido não encontrado.", 404);

    const pedido = pedidoData as Pedido;
    if (pedido.usuario_id !== userData.user.id) {
      return fail("SEM_PERMISSAO", "Pedido de outro usuário.", 403);
    }
    if (pedido.status === "pago") {
      return json({ pedido_id: pedido.id, status: "pago", ja_pago: true });
    }
    if (!["pendente", "aguardando_pagamento"].includes(pedido.status)) {
      return fail("PEDIDO_INDISPONIVEL", `Pedido está ${pedido.status}.`, 409);
    }
    if (new Date(pedido.expira_em).getTime() <= Date.now()) {
      await admin.rpc("expirar_reservas_pendentes");
      return fail("PEDIDO_EXPIRADO", "A reserva expirou. Selecione os ingressos novamente.", 410);
    }
    if (pedido.metodo_pagamento !== metodo) {
      return fail("METODO_DIVERGENTE", "O método não corresponde ao pedido.", 409);
    }

    const { data: itensData, error: itensError } = await admin
      .from("pedidos_itens")
      .select("quantidade,preco_unitario,subtotal,ingressos_tipos(nome)")
      .eq("pedido_id", pedidoId);
    if (itensError) throw itensError;
    const itens = (itensData ?? []) as Item[];
    if (itens.length === 0) return fail("PEDIDO_SEM_ITENS", "Pedido sem itens.", 409);

    const { data: evento, error: eventoError } = await admin
      .from("eventos")
      .select("id,nome,status")
      .eq("id", pedido.evento_id)
      .maybeSingle();
    if (eventoError) throw eventoError;

    const { data: profile, error: profileError } = await admin
      .from("profiles")
      .select("email,nome")
      .eq("id", pedido.usuario_id)
      .maybeSingle();
    if (profileError) throw profileError;
    if ((evento as { status?: string } | null)?.status !== "publicado") {
      return fail("EVENTO_INDISPONIVEL", "O evento não está disponível para venda.", 409);
    }
    if (!profile?.email) {
      return fail("EMAIL_AUSENTE", "A conta não possui e-mail para pagamento.", 422);
    }

    const descricao = `${evento?.nome ?? "Evento AFEST"} - Ingressos AFEST`;
    const notificationUrl = publicFunctionUrl("mercado-pago-webhook");

    // Idempotência: reaproveita cobrança pendente e ainda válida.
    const { data: existente } = await admin
      .from("pagamentos")
      .select("id,transacao_id,status,payload,criado_em")
      .eq("pedido_id", pedidoId)
      .eq("status", "pendente")
      .order("criado_em", { ascending: false })
      .limit(1)
      .maybeSingle();

    if (existente?.payload) {
      const payload = existente.payload as Record<string, unknown>;
      const criadoEm = new Date(existente.criado_em).getTime();
      const validadeMs = 25 * 60 * 1000;
      if (Date.now() - criadoEm < validadeMs) {
        if (metodo === "pix" && payload.qr_code) {
          return json({ pedido_id: pedido.id, tipo: "pix", status: "pendente", ...payload });
        }
        if (metodo === "cartao" && payload.init_point) {
          return json({ pedido_id: pedido.id, tipo: "cartao", status: "pendente", ...payload });
        }
      }
    }

    if (metodo === "pix") {
      const response = await fetch(`${MP_API}/v1/payments`, {
        method: "POST",
        headers: {
          Authorization: `Bearer ${mpToken}`,
          "Content-Type": "application/json",
          "X-Idempotency-Key": pedido.id,
        },
        body: JSON.stringify({
          transaction_amount: Number(pedido.valor_total),
          description: descricao,
          payment_method_id: "pix",
          external_reference: pedido.id,
          notification_url: notificationUrl,
          payer: { email: profile.email, first_name: profile.nome ?? "Cliente" },
          metadata: { pedido_id: pedido.id, evento_id: pedido.evento_id },
        }),
      });

      const payment = await response.json();
      if (!response.ok) {
        console.error("mercado_pago_pix_error", response.status, payment?.message ?? "erro");
        return fail(
          "GATEWAY_ERRO",
          payment?.message ?? "Não foi possível criar a cobrança Pix.",
          502,
        );
      }

      const point = payment?.point_of_interaction?.transaction_data ?? {};
      const payload = {
        qr_code: point.qr_code ?? null,
        qr_code_base64: point.qr_code_base64 ?? null,
        ticket_url: point.ticket_url ?? null,
        expiracao: payment?.date_of_expiration ?? null,
      };

      await admin.from("pagamentos").upsert(
        {
          pedido_id: pedido.id,
          provedor: "mercadopago",
          transacao_id: String(payment.id),
          valor: Number(pedido.valor_total),
          metodo: "pix",
          status: mapPaymentStatus(payment.status),
          payload,
        },
        { onConflict: "provedor,transacao_id" },
      );

      await admin
        .from("pedidos")
        .update({ status: "aguardando_pagamento", referencia_externa: String(payment.id) })
        .eq("id", pedido.id);

      return json({
        pedido_id: pedido.id,
        tipo: "pix",
        status: mapPaymentStatus(payment.status),
        ...payload,
      });
    }

    const returnUrl = requireEnv("APP_PAYMENT_RETURN_URL");
    const preferenceBody: Record<string, unknown> = {
      items: itens.map((item) => ({
        title: `${evento?.nome ?? "Evento AFEST"} - ${nomeTipo(item)}`,
        quantity: item.quantidade,
        unit_price: Number(item.preco_unitario),
        currency_id: "BRL",
      })),
      payer: { email: profile.email, name: profile.nome ?? "Cliente" },
      external_reference: pedido.id,
      notification_url: notificationUrl,
      statement_descriptor: "AFEST",
      payment_methods: {
        installments: 12,
        excluded_payment_types: [{ id: "ticket" }, { id: "atm" }, { id: "bank_transfer" }],
      },
      metadata: { pedido_id: pedido.id, evento_id: pedido.evento_id },
    };

    if (returnUrl) {
      preferenceBody.back_urls = {
        success: `${returnUrl}?pedido=${pedido.id}&status=success`,
        failure: `${returnUrl}?pedido=${pedido.id}&status=failure`,
        pending: `${returnUrl}?pedido=${pedido.id}&status=pending`,
      };
      preferenceBody.auto_return = "approved";
    }

    const response = await fetch(`${MP_API}/checkout/preferences`, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${mpToken}`,
        "Content-Type": "application/json",
        "X-Idempotency-Key": pedido.id,
      },
      body: JSON.stringify(preferenceBody),
    });

    const preference = await response.json();
    if (!response.ok) {
      console.error("mercado_pago_preference_error", response.status, preference?.message ?? "erro");
      return fail(
        "GATEWAY_ERRO",
        preference?.message ?? "Não foi possível criar o pagamento com cartão.",
        502,
      );
    }

    const payload = {
      init_point: preference?.init_point ?? null,
      sandbox_init_point: preference?.sandbox_init_point ?? null,
      preference_id: preference?.id ?? null,
    };

    await admin.from("pagamentos").upsert(
      {
        pedido_id: pedido.id,
        provedor: "mercadopago",
        transacao_id: String(preference.id),
        valor: Number(pedido.valor_total),
        metodo: "cartao",
        status: "pendente",
        payload,
      },
      { onConflict: "provedor,transacao_id" },
    );

    await admin
      .from("pedidos")
      .update({ status: "aguardando_pagamento", referencia_externa: String(preference.id) })
      .eq("id", pedido.id);

    return json({
      pedido_id: pedido.id,
      tipo: "cartao",
      status: "pendente",
      ...payload,
    });
  } catch (error) {
    console.error("criar_pagamento_error", error instanceof Error ? error.message : String(error));
    return fail("ERRO_INTERNO", "Não foi possível iniciar o pagamento.", 500);
  }
});
