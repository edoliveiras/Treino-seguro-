# Histórico de migrações — Treino Seguro

Verificação direta em 01/12/2026:

- O Supabase de produção registra 33 migrações aplicadas.
- O repositório contém os 33 arquivos SQL correspondentes.
- As três migrações de novembro reforçam a autorização administrativa:
  - `20261122174553_require_active_verified_admin_for_account_actions.sql`: exige administrador ativo e com e-mail confirmado para suspender, reativar ou excluir contas.
  - `20261122175003_require_active_verified_admin_for_training_access.sql`: revalida a situação atual do administrador nas permissões de treino, bloqueando tokens antigos após suspensão ou perda da confirmação.
  - `20261124172610_require_active_verified_admin_for_profile_directory.sql`: limita a leitura do diretório completo de perfis a administradores atualmente ativos e confirmados.
- A migração `20261201170000_move_admin_helper_to_private_schema.sql` move `is_treino_admin()` do esquema público para o esquema interno `private` e atualiza as três funções administrativas de treino para usar a função interna. As políticas RLS mantêm a dependência da mesma função; o esquema interno concede uso apenas a `authenticated` e `service_role`, sem acesso a `anon` ou `public`.
- Quatro arquivos que faltavam em uma verificação anterior foram recuperados exatamente do campo `statements` do registro `supabase_migrations.schema_migrations` do próprio projeto Supabase:
  - `20261111214532_private_food_photo_storage.sql`
  - `20261111214904_record_optional_food_photo_consent.sql`
  - `20261111215333_require_both_consents_for_food_photos.sql`
  - `20261111220005_require_active_account_for_food_photo_updates.sql`

A recuperação desses quatro arquivos foi somente de código-fonte; eles não foram reaplicados. A migração de 01/12 não altera registros de usuários nem dados de saúde.

O teste SQL automatizado carrega os 33 arquivos em PostgreSQL temporário com stubs mínimos de Supabase Auth e Storage, na mesma ordem registrada no banco. O resultado é um teste simulado de CI e não substitui a homologação no Supabase real.
