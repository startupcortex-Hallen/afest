-- AFEST - 0006 - Realtime e expiração automática de reservas
-- A expiração também pode ser agendada pela Edge Function expirar-reservas.

do $$
declare
  v_schema text;
begin
  begin
    execute 'alter publication supabase_realtime add table public.mensagens';
  exception when duplicate_object or undefined_object then
    null;
  end;

  begin
    execute 'alter publication supabase_realtime add table public.notificacoes';
  exception when duplicate_object or undefined_object then
    null;
  end;

  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    begin
      perform cron.unschedule('afest_expirar_reservas');
    exception when others then
      null;
    end;
    begin
      perform cron.schedule(
        'afest_expirar_reservas',
        '* * * * *',
        'select public.expirar_reservas_pendentes();'
      );
    exception when others then
      raise notice 'pg_cron indisponível para agendar expiração: %', sqlerrm;
    end;
  end if;
end
$$;
