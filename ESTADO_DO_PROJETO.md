# ESTADO DO PROJETO — Treino Seguro
Última atualização: 02/12/2026

## 1. Aplicativo
- Aplicativo web em português, responsivo e mobile-first, destinado a adultos (18+), desenvolvido em React, TypeScript e Vite.
- Áreas: Início, Avaliação, Treino, Montar treino, Exercícios, Nutrição, Evolução, Ciência e Privacidade.
- Inclui avaliação educativa, filtros por grupos musculares e modalidades, biblioteca de exercícios, diário alimentar, registros de evolução e informações científicas.
- A avaliação considera idade declarada, peso, altura, objetivo, disponibilidade, local, nível, dores e condições informadas. IMC é apenas triagem; não é diagnóstico.
- Dor ou limitação não gera diagnóstico nem prescrição automática; a biblioteca oculta movimentos classificados com alerta compatível e o montador de treino exige avaliação individual quando necessário.
- O diário alimentar permite registrar refeições em texto. O envio de fotos de alimentos está temporariamente desabilitado até a integração do cliente com Storage privado e a homologação de consentimento, exclusão e retenção.

## 2. Cadastro e acesso
- O código contém cadastro, login por e-mail e senha, confirmação por e-mail, reenvio do link, recuperação e redefinição de senha.
- O acesso privado depende de confirmação do e-mail e status ativo da conta.
- O telefone é coletado somente como dado de contato. Não é único, não é verificado e não é usado para login, recuperação ou envio de mensagens.
- Não há integração com serviços de mensagens, SMS ou autenticação por telefone.
- Termos e Política estão no aplicativo, mas precisam de revisão jurídica, definição do controlador, canal de atendimento e prazos de retenção.

## 3. Supabase e dados
- O cliente do aplicativo contém a configuração pública de conexão com um projeto Supabase dedicado. A chave usada no navegador é do tipo publicável; nenhuma chave de serviço deve ficar no cliente.
- O código inclui migrações de contas, consentimentos, administração e registros de saúde, com políticas RLS para limitar dados à própria conta ativa e com consentimento vigente.
- A migração de 09/11/2026 renomeia o telefone para campo de contato, remove sua função de identificador único e revoga o acesso aos artefatos históricos de verificação telefônica, sem apagar dados dessas tabelas.
- O código implementa sincronização de dados pessoais somente após autorização específica de dados de saúde. A revogação deve impedir novas leituras e gravações.
- Registro histórico de 16/11/2026, revisado por conferência direta em 01/12/2026: o projeto Supabase dedicado está ativo e saudável na região us-east-1. O banco registra 33 migrações e o repositório contém os 33 arquivos correspondentes. As migrações de 22/11/2026 reforçam que suspensão ou perda da confirmação de e-mail do administrador bloqueia as RPCs de suspensão, reativação e exclusão e também remove o acesso administrativo às tabelas e funções de treino, mesmo que reste um token antigo com papel administrativo. A migração 32, aplicada em 24/11/2026, também altera a política de leitura de perfis para exigir `public.is_treino_admin()` no acesso ao diretório administrativo; um token antigo de administrador suspenso ou sem confirmação de e-mail passa a enxergar somente o próprio perfil. A migração 33, aplicada em 01/12/2026, moveu `is_treino_admin()` para o esquema interno `private` e atualizou as três funções administrativas de treino para chamá-la, preservando as dependências das políticas RLS. O teste SQL agora cobre o diretório após suspensão e após perda da confirmação de e-mail. Quatro scripts históricos foram recuperados exatamente do registro de migrações do próprio banco em 16/11/2026 e adicionados ao repositório sem reaplicá-los. Em 02/12/2026, foi corrigida uma divergência da fonte da migração de treinos: nesse ponto da sequência, a coluna ainda se chama `whatsapp_e164`; a migração seguinte a renomeia para `phone_e164` e recria a view administrativa. O arquivo agora corresponde ao SQL registrado no banco. Há 4 contas de autenticação/perfis (3 com e-mail confirmado e 1 pendente), 1 administrador em auth.users.app_metadata com perfil ativo e e-mail confirmado; as 11 tabelas públicas estão com RLS ativo. Foram observadas 27 políticas no esquema public e 4 políticas em storage.objects. Existem 3 registros de saúde, dos quais 1 ainda contém uma foto antiga codificada; o bucket privado food-photos está ativo e sem objetos.
- As funções Edge `admin-account`, `food-photo-consent`, `delete-my-account` e `export-my-data` estão ativas com verificação JWT obrigatória. Em 16/11/2026, as fontes das três últimas foram recuperadas do ambiente implantado e incluídas no repositório; suas operações ainda precisam de testes ponta a ponta. A consulta não expôs nem alterou segredos.
- O banco está hospedado fora do Brasil; a transferência internacional de dados precisa ser avaliada na revisão jurídica/LGPD.
- Não foi comprovada a entrega real de e-mails nem a configuração efetiva de SMTP, templates e URLs de retorno. Cadastro, confirmação, reenvio e recuperação ainda precisam de homologação com caixas de e-mail controladas.
- O envio de fotos de alimentos está temporariamente desabilitado no cliente. O banco bloqueia novos dados de imagem embutidos nos registros; o único registro legado com imagem foi preservado. O bucket privado existe, mas ainda não há objetos e a integração do cliente ao Storage não está concluída. Fotos de evolução continuam desabilitadas.

## 4. Administração
- Existe painel de administração restrito a contas com papel administrativo no token de autenticação.
- O painel lista apenas dados cadastrais e permite suspender, reativar e excluir contas por uma função protegida no servidor.
- A função `admin-account` está implantada e ativa no Supabase, com JWT obrigatório. A conta administrativa existente foi confirmada por consulta direta. As migrações 30 e 31 exigem que o administrador esteja ativo e com e-mail confirmado tanto no Auth quanto no perfil antes de executar suspensão, reativação ou exclusão e antes de acessar as permissões de treino; isso bloqueia o uso de um token antigo após suspensão. As operações ainda precisam de teste ponta a ponta com uma conta autenticada real.
- O painel não deve exibir avaliações, refeições, peso, medidas ou outros dados de saúde.

## 5. Testes e validação
- Última execução detalhada do CI confirmada: 02/12/2026, com sucesso. O trabalho `build` concluiu `npm install`, `npm test` (45 testes em 9 arquivos), `npm run build`, verificação de tipos das quatro funções Edge e teste SQL das 33 migrações em PostgreSQL temporário com stubs mínimos do Supabase Auth e Storage. O teste SQL é automatizado e simulado; não substitui homologação no Supabase real. A execução de 01/12 havia falhado no teste SQL porque `20261109180059_training_programs_and_assignments.sql` referenciava `profiles.phone_e164` antes de `20261109180703_phone_contact_only.sql` renomear `whatsapp_e164` para `phone_e164`. A fonte foi restaurada para `whatsapp_e164`, conforme o SQL efetivamente registrado na migração aplicada em produção; a migração seguinte faz a renomeação e reconstrói a view. Após essa correção, os testes SQL das 33 migrações passaram.
- Os testes SQL usam stubs mínimos de Supabase Auth em PostgreSQL temporário. São testes automatizados simulados; não comprovam que as migrações estejam aplicadas no Supabase real.
- Os testes de interface foram atualizados para refletir o filtro atual da biblioteca e o caminho correto para marcar exercícios no plano.
- Ainda faltam testes reais de cadastro, confirmação de e-mail, recuperação, isolamento entre duas contas, consentimento, revogação, exclusão e ações administrativas no Supabase de homologação.

- Verificação dos avisos do Supabase em 02/12/2026: a proteção contra senhas comprometidas continua desativada. A função `private.is_treino_admin()` foi movida para o esquema interno `private`, fora do esquema público da API; o uso é concedido a `authenticated` e `service_role`, sem acesso a `anon`. As três funções administrativas de treino foram atualizadas para chamá-la e continuam `SECURITY INVOKER`. O verificador não aponta mais o aviso de função `SECURITY DEFINER` exposta. A função mantém `search_path` fixo e verifica a identidade, o papel, a confirmação do e-mail e a situação atual da conta. Há quatro índices sem utilização registrada; nenhum foi removido. O projeto ainda declara dependências como `latest`, usa `npm install` e não tem arquivo de bloqueio de versões. A branch principal está sem proteção e sem verificações obrigatórias; a conexão de leitura usada neste acompanhamento não permite alterar essa configuração.

- Verificação de hospedagem em 02/12/2026: a implantação de produção ligada ao estado atual está `READY`, com o domínio `treino-seguro.vercel.app` verificado e a implantação mais recente associada ao estado atual da branch principal. O CI de 02/12 confirmou separadamente testes, compilação, quatro verificações `deno check` e SQL simulado das 33 migrações.

## 6. Pendências antes de uma versão real e segura
1. Homologar cadastro, confirmação, reenvio e recuperação de senha com e-mails reais controlados; verificar templates, remetente, domínio e URLs de retorno. Nenhum envio foi provocado nesta verificação.
2. Testar ponta a ponta, com duas contas reais, persistência, isolamento, consentimento, revogação, exclusão e ações administrativas. O teste transacional real anterior comprovou isolamento entre dois alunos e foi revertido; a preservação do histórico ao editar planos foi comprovada no CI simulado, não em teste real no Supabase.
3. Ativar a proteção do Supabase Auth contra senhas vazadas; o verificador de segurança ainda aponta essa opção como desativada e a conexão disponível não permite alterá-la.
4. Fazer revisão clínica/editorial por profissionais habilitados.
5. Fazer revisão jurídica da LGPD, Termos, Política, controlador, canal de atendimento, retenção, backups e transferência internacional de dados.
6. Fazer revisão independente de segurança e privacidade.
7. Homologar o ciclo completo de armazenamento e exclusão dos registros com fotos de alimentos, mediante consentimento.
8. Fazer teste final de navegação e autenticação na versão de produção antes de abrir o cadastro ao público.
9. Fazer revisão independente do uso de `SECURITY DEFINER` em `private.is_treino_admin()`, confirmar que o esquema `private` continua fora dos esquemas REST expostos e manter testes equivalentes das 14 políticas RLS que dependem do helper.
10. Fixar as versões de todas as dependências e adicionar arquivo de bloqueio antes de novas atualizações.

## 7. Regra de produto
O telefone é apenas contato. O projeto não deve configurar, chamar, integrar ou depender de serviços de mensagens, SMS ou verificação por telefone. O fluxo de conta usa e-mail.


## Treinos por nível e painel do professor — 09/11/2026

- Modelos educativos prontos: iniciante (corpo inteiro, 2–3 dias alternados), intermediário (superior/inferior, 3–4 dias) e avançado (empurrar/puxar/pernas, 4–6 dias). Cada sessão tem seis exercícios.
- Ciclo de sete semanas com progressão gradual, controle de esforço, pausas ajustáveis e semana final mais leve. A periodização é uma estrutura didática, não uma exigência clínica.
- Cada exercício mostra nome simples, nome técnico secundário, séries, repetições ou duração, descanso, ritmo, versão academia/casa, adaptações educativas para joelho e lombar e orientação para procurar profissional.
- O aluno escolhe o dia da divisão, marca exercícios ou a sessão inteira e guarda histórico diário. Treinos de exemplo também registram conclusões antes da atribuição do professor.
- O painel privado do administrador inclui criação/edição/cópia de planos, busca e filtros, atribuição para vários alunos, substituição e remoção de atribuições e diretório cadastral com nome, e-mail, telefone de contato, nível e treino atual.
- As migrações das tabelas de treino, atribuições, histórico, políticas RLS e funções administrativas foram aplicadas ao Supabase. A conta proprietária está com papel administrativo confirmado.
- Teste transacional no Supabase, com duas contas temporárias: o aluno A leu o próprio treino e registrou conclusão; o aluno B não conseguiu ler nem escrever no treino do aluno A. A edição do plano e a preservação do histórico são verificadas pelo teste SQL simulado do CI; não foram confirmadas em teste transacional real no Supabase. A massa do teste real de isolamento foi revertida; não ficaram contas, planos ou conclusões de teste.
- Verificação em 24/11/2026: a implantação de produção ligada ao estado atual da branch principal está `READY`, com o domínio `treino-seguro.vercel.app` verificado. O log confirma compilação e implantação concluídas; isso confirma publicação técnica, mas não substitui os testes automáticos do fluxo nem o teste final de navegação, cadastro e e-mail.
- Fotos dos exemplos são ilustrativas; o atalho de fotos abre uma busca específica e o YouTube abre uma busca pelo nome simples/técnico. O professor pode cadastrar links diretos de foto e vídeo no editor.
- O telefone permanece somente como dado de contato, sem envio de mensagens, SMS ou autenticação por telefone.

### Pendências e recomendações
- A proteção do Supabase Auth contra senhas vazadas continua desativada segundo o verificador de segurança. Recomenda-se ativá-la antes de abrir o cadastro ao público; essa configuração não pôde ser alterada pela conexão disponível.
- Há 4 contas cadastradas, mas ainda faltam testes ponta a ponta recentes com contas reais para cadastro, confirmação, recuperação, isolamento, consentimento, exportação, exclusão e ações administrativas. O teste transacional anterior de isolamento entre dois alunos foi revertido.
- A execução automática detalhada de 16/11/2026 passou nos testes, compilação, verificação de tipos das quatro funções Edge e SQL simulado. As migrações 30 e 31 e os novos testes negativos foram adicionados em 22/11; a aprovação dessa nova execução ainda não foi confirmada.
