# Bootstrap do primeiro administrador (AFEST)

O seed de demonstração cria apenas organizador. Nenhum evento sai de `pendente`
sem um admin, e o app não permite autopromoção. O primeiro admin deve ser criado
manualmente, com auditoria.

## Pré-requisitos

1. Aplique a migration `20261112000700_p0_fixes.sql` no projeto Supabase.
2. Crie a conta pelo fluxo normal de cadastro do AFEST (e-mail/senha).
3. Confirme o e-mail da conta. A função recusa usuários sem e-mail confirmado.

## Promoção (SQL Editor do Supabase)

Execute como `postgres` no SQL Editor:

```sql
select public.bootstrap_admin('admin@seudominio.com');
```

Resultado esperado:

```json
{"user_id":"...","email":"admin@seudominio.com","tipo_usuario":"admin","alterado":true}
```

Verificação:

```sql
select id, nome, email, tipo_usuario, status
from public.profiles
where lower(email) = lower('admin@seudominio.com');
```

## Segurança

- A função é `security definer` e usa `search_path = ''`.
- `execute` foi revogado de `public`, `anon` e `authenticated`.
- Não existe chamada no aplicativo, RPC pública ou Edge Function de promoção.
- A promoção gera registro em `public.auditoria_logs` com `acao = 'admin_bootstrap'`.
- Para remover o acesso, altere `tipo_usuario` pelo console de admin ou SQL,
  sempre com outro admin já ativo.

## Por que não usar seed?

O seed roda em qualquer ambiente novo. Criar admin com senha fixa ou e-mail
conhecido seria uma credencial pública. O bootstrap manual mantém a promoção
explícita, auditável e fora do alcance do cliente.
