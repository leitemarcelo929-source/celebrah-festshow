-- CELEBRAH FESTSHOW — endurecer o isolamento do provisionamento.
-- A função SECURITY DEFINER não deve residir no schema exposto public.

create schema if not exists private;

revoke all on schema private from public;
revoke all on schema private from anon;
grant usage on schema private to authenticated;

alter function public.provision_tenant(text, text) set schema private;

revoke all on function private.provision_tenant(text, text) from public;
revoke all on function private.provision_tenant(text, text) from anon;
grant execute on function private.provision_tenant(text, text) to authenticated;

comment on function private.provision_tenant(text, text) is
  'Função interna não exposta pela Data API; cria atomicamente tenant e primeiro membership owner usando auth.uid().';
