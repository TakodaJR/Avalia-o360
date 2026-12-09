# Rede 360 · Feedback 360 Takoda (versão oficial)

App de uma página (`index.html`) ligado ao Supabase. Publicado pelo Vercel a partir deste repositório.

## Login
- **Entrar com Google** (conta @takodadatacenters.com) ou **link por e-mail**.
- Só entra quem está cadastrado na tabela `profiles` (lista oficial do RH). O banco recusa qualquer outro e-mail.
- Quem tem `papel = admin` vê o seletor **Meu Rede 360 / Painel do RH**.

## Configuração (uma vez)
1. **Google Cloud** (não precisa do TI; qualquer conta Google serve): em console.cloud.google.com, criar o projeto "Rede 360" →
   *Google Auth Platform / Tela de consentimento OAuth*: público **Externo**, nome "Rede 360", seu e-mail de suporte →
   *Clientes → Criar cliente* → Aplicativo da Web → URI de redirecionamento autorizado:
   `https://uensfxlbwiwmdiucaukx.supabase.co/auth/v1/callback` → copiar o ID e a chave secreta →
   em *Público*, clicar em **Publicar aplicativo** (só usa nome e e-mail, não precisa de verificação do Google).
   Quem pode entrar continua sendo decidido pelo banco: só a lista do RH.
2. **Supabase → Authentication → Sign In / Providers → Google**: ligar e colar ID do cliente e chave secreta.
3. **Supabase → Authentication → URL Configuration**: em *Site URL* e *Redirect URLs*, colocar o endereço do Vercel (ex.: `https://rede360.vercel.app`).
4. (Opcional, para o link por e-mail) **Authentication → Emails → SMTP**: configurar um serviço de envio (ex.: Brevo). Sem isso, use só o Google.

## Banco
- `supabase/schema_base.sql`: estrutura base.
- `supabase/migracao_perguntas_executivos.sql` e `supabase/migracao_v2.sql`: já aplicadas no projeto `rede360-teste`. Para um projeto novo, rode na ordem: base → perguntas/executivos → v2.

## Tutorial
No primeiro acesso, cada pessoa vê um guia rápido de acordo com o perfil (colaborador, líder ou RH). Ele pode ser reaberto no botão **?** do menu.

## Etapas
O RH controla tudo no **Painel do RH → Visão geral**: data de início e duração da rede (padrão 40 dias), avançar para Avaliação e para Resultados.
