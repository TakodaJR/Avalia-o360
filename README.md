# Rede 360 · Feedback 360 Takoda (versão oficial)

App de uma página (`index.html`) ligado ao Supabase. Publicado pelo Vercel a partir deste repositório.

## Login
- **Primeiro acesso:** a pessoa informa o e-mail @takodadatacenters.com e a **matrícula** (precisam bater com a lista do RH) e cria uma senha de pelo menos 8 caracteres.
- **Depois:** entra com e-mail e senha.
- **Esqueceu a senha:** o RH vai em *Painel do RH → Colaboradores → Liberar nova senha*, e a pessoa refaz o primeiro acesso.
- 5 tentativas erradas de matrícula bloqueiam aquele e-mail por 1 hora.
- Não depende de Google, de envio de e-mail nem do TI.

## Configuração (uma vez)
- **Supabase → Authentication → URL Configuration**: *Site URL* com o endereço do Vercel.
- Nada mais é obrigatório. (Google e link por e-mail ficam desligados.)

## Banco
- `supabase/schema_base.sql`: estrutura base.
- `supabase/migracao_perguntas_executivos.sql` e `supabase/migracao_v2.sql`: já aplicadas no projeto `rede360-teste`. Para um projeto novo, rode na ordem: base → perguntas/executivos → v2.

## Tutorial
No primeiro acesso, cada pessoa vê um guia rápido de acordo com o perfil (colaborador, líder ou RH). Ele pode ser reaberto no botão **?** do menu.

## Etapas
O RH controla tudo no **Painel do RH → Visão geral**: data de início e duração da rede (padrão 40 dias), avançar para Avaliação e para Resultados.
