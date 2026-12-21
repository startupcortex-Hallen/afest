import { adminClient, clientWithAuth } from "../_shared/supabase.ts";
import { corsHeaders, fail, json } from "../_shared/http.ts";

type Body = { usuario_id?: string };

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return fail("METODO_NAO_PERMITIDO", "Use POST.", 405);

  const authHeader = req.headers.get("Authorization");
  if (!authHeader) return fail("NAO_AUTENTICADO", "Sessão ausente.", 401);

  try {
    const userClient = clientWithAuth(authHeader);
    const token = authHeader.replace(/^Bearer\s+/i, "");
    const { data: userData, error: userError } = await userClient.auth.getUser(token);
    if (userError || !userData.user) return fail("NAO_AUTENTICADO", "Sessão inválida.", 401);

    const body = (await req.json().catch(() => ({}))) as Body;
    const callerId = userData.user.id;
    const targetId = body.usuario_id ?? callerId;

    const admin = adminClient();

    if (targetId !== callerId) {
      const { data: caller } = await admin
        .from("profiles")
        .select("tipo_usuario,status")
        .eq("id", callerId)
        .maybeSingle();
      if (caller?.tipo_usuario !== "admin" || caller?.status !== "ativo") {
        return fail("SEM_PERMISSAO", "Somente administradores podem excluir outra conta.", 403);
      }
    }

    // Executa a anonimização com o JWT do chamador para que auth.uid() e is_admin() funcionem.
    const rpcName = targetId === callerId ? "anonimizar_minha_conta" : "admin_anonimizar_conta";
    const rpcArgs = targetId === callerId ? {} : { p_user_id: targetId };
    const { error: rpcError } = await userClient.rpc(rpcName, rpcArgs);
    if (rpcError) {
      console.error("anonimizacao_error", rpcError.message);
      return fail("ANONIMIZACAO_FALHOU", rpcError.message, 500);
    }

    const anonymizedEmail = `excluido+${targetId}@invalido.afest.local`;
    const { error: authError } = await admin.auth.admin.updateUserById(targetId, {
      email: anonymizedEmail,
      password: `${crypto.randomUUID()}${crypto.randomUUID()}`,
      email_confirm: true,
      ban_duration: "876000h",
      user_metadata: {
        nome: "Conta excluída",
        telefone: null,
        tipo_usuario: "usuario",
        anonimizado: true,
      },
    });

    if (authError) {
      console.error("auth_ban_error", authError.message);
      return fail(
        "BLOQUEIO_FALHOU",
        "Os dados foram anonimizados, mas o acesso precisa ser bloqueado manualmente.",
        500,
      );
    }

    await admin.from("auditoria_logs").insert({
      usuario_id: targetId,
      acao: targetId === callerId ? "conta_excluida_titular" : "conta_excluida_admin",
      tabela: "auth.users",
      registro_id: targetId,
      informacoes: { retencao: "pedidos_pagos_preservados_para_obrigacao_fiscal" },
    });

    return json({ ok: true, usuario_id: targetId });
  } catch (error) {
    console.error("excluir_conta_error", error instanceof Error ? error.message : String(error));
    return fail("ERRO_INTERNO", "Falha ao excluir conta.", 500);
  }
});
