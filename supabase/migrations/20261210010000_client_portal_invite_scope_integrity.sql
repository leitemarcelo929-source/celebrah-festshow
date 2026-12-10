-- CELEBRAH FESTSHOW — reforço da integridade entre convite e autorização.
-- Impede que uma associação válida de convite seja reaproveitada para outro evento/cliente.
-- Executado somente em Supabase local/CI.

alter table private.client_portal_invites
  add constraint client_portal_invites_identity_scope_uidx
  unique (id, tenant_id, client_id, event_id);

alter table private.client_event_access
  drop constraint client_event_access_invite_id_fkey;

alter table private.client_event_access
  add constraint client_event_access_invite_scope_fk
  foreign key (invite_id, tenant_id, client_id, event_id)
  references private.client_portal_invites (id, tenant_id, client_id, event_id)
  on delete restrict;

comment on constraint client_event_access_invite_scope_fk
  on private.client_event_access is
  'Garante que a autorização use exatamente o mesmo convite, empresa, cliente e evento.';
