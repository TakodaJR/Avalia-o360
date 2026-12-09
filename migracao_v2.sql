-- =====================================================================
-- Rede 360 · migração para as regras da v2
--  1. Metas anuais e 9 Box: só o RH vê e edita
--  2. Balizamento: notas do líder para a própria equipe ficam guardadas
--     até ele aprovar todas e fazer o envio final (com 1 ajuste permitido)
--  3. Resultados: liberados só na etapa 3 (exceto para o RH), sem as notas
--     guardadas, com anonimato (grupo com menos de 2 respostas fica oculto)
--  4. Mudança de etapa pelo RH (expira convites em aberto)
-- =====================================================================

-- ---------- 1. Metas anuais / 9 Box (só RH) ----------
drop table if exists public.potencial cascade;
drop function if exists public.carimbar_potencial() cascade;
drop function if exists public.e_lider_de(uuid) cascade;

create table if not exists public.metas (
  ciclo_id       uuid not null references public.ciclos(id) on delete cascade,
  pessoa_id      uuid not null references public.profiles(id) on delete cascade,
  nota           numeric(4,1) not null check (nota between 0 and 10),
  atualizado_por uuid references public.profiles(id) on delete set null,
  atualizado_em  timestamptz not null default now(),
  primary key (ciclo_id, pessoa_id)
);
alter table public.metas enable row level security;
create policy metas_rh on public.metas for all to authenticated using (is_admin()) with check (is_admin());

create or replace function public.carimbar_meta() returns trigger
language plpgsql security definer set search_path = public as $$
begin new.atualizado_por := meu_id(); new.atualizado_em := now(); return new; end $$;
create trigger meta_carimbo before insert or update on public.metas
  for each row execute function public.carimbar_meta();

alter table public.ciclos add column if not exists cortes_9box jsonb not null default '{"x":[6,8],"y":[6,8]}'::jsonb;

-- ---------- 2. Balizamento ----------
alter table public.avaliacoes
  add column if not exists guardada boolean not null default false,
  add column if not exists aprovada boolean not null default false,
  add column if not exists notas_originais jsonb;
comment on column public.avaliacoes.guardada is 'Nota do líder para a própria equipe: fica fora dos resultados até o envio final do balizamento';

-- notas de 0 a 10 (ou null = em branco)
alter table public.avaliacoes drop constraint if exists avaliacoes_notas_0a10;
alter table public.avaliacoes add constraint avaliacoes_notas_0a10
  check (not jsonb_path_exists(notas, '$.* ? (@.type() == "number" && (@ < 0 || @ > 10))'));

create table if not exists public.balizamento (
  ciclo_id    uuid not null references public.ciclos(id) on delete cascade,
  lider_id    uuid not null references public.profiles(id) on delete cascade,
  ajustado_em timestamptz,
  enviado_em  timestamptz,
  primary key (ciclo_id, lider_id)
);
alter table public.balizamento enable row level security;
create policy balizamento_ler on public.balizamento for select to authenticated
  using (lider_id = meu_id() or is_admin());

-- Toda nota do líder para a equipe entra guardada (o app não consegue mudar isso)
create or replace function public.guardar_nota_lider() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.guardada := new.tipo = 'equipe' and not exists (
    select 1 from balizamento b where b.ciclo_id = new.ciclo_id and b.lider_id = new.avaliador_id and b.enviado_em is not null);
  new.aprovada := false; new.notas_originais := null;
  return new;
end $$;
drop trigger if exists avaliacao_guardar on public.avaliacoes;
create trigger avaliacao_guardar before insert on public.avaliacoes
  for each row execute function public.guardar_nota_lider();

-- Avaliação enviada continua imutável; só as funções do balizamento podem mexer
create or replace function public.bloquear_alteracao_avaliacao() returns trigger
language plpgsql set search_path = public as $$
begin
  if current_setting('role', true) = 'authenticated'
     and coalesce(current_setting('rede360.balizamento', true), '') <> 'on' then
    raise exception 'Avaliação já enviada não pode ser alterada.';
  end if;
  return coalesce(new, old);
end $$;

-- O UPDATE do balizamento não pode trocar a data de envio da avaliação
create or replace function public.carimbar_cargo() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    select cargo into new.cargo_avaliado from profiles where id = new.avaliado_id;
    new.enviado_em := now();
  else
    new.cargo_avaliado := old.cargo_avaliado; new.enviado_em := old.enviado_em;
  end if;
  return new;
end $$;

create or replace function public.bal_guarda(eu uuid, c uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if eu is null then raise exception 'Faça login de novo.'; end if;
  if not avaliacao_aberta() then raise exception 'O balizamento só funciona durante a etapa de avaliação.'; end if;
  if exists (select 1 from balizamento where ciclo_id = c and lider_id = eu and enviado_em is not null) then
    raise exception 'O balizamento já foi enviado e não pode mais ser alterado.';
  end if;
end $$;

-- Ajuste único das notas: {"<id da pessoa>": {"res": 8, "cri": null, ...}, ...}
create or replace function public.bal_ajustar(ajustes jsonb) returns integer
language plpgsql security definer set search_path = public as $$
declare eu uuid := meu_id(); c uuid := ciclo_atual(); n int := 0; r record; antes jsonb; depois jsonb; muda int;
begin
  perform bal_guarda(eu, c);
  if exists (select 1 from balizamento where ciclo_id = c and lider_id = eu and ajustado_em is not null) then
    raise exception 'O ajuste de notas já foi usado.';
  end if;
  perform set_config('rede360.balizamento', 'on', true);
  update avaliacoes set notas_originais = notas
   where avaliador_id = eu and ciclo_id = c and tipo = 'equipe' and guardada and notas_originais is null;
  for r in select key, value from jsonb_each(coalesce(ajustes, '{}'::jsonb)) loop
    select notas into antes from avaliacoes
     where avaliador_id = eu and avaliado_id = r.key::uuid and ciclo_id = c and tipo = 'equipe' and guardada;
    continue when not found;
    select antes || coalesce(jsonb_object_agg(k, v), '{}'::jsonb) into depois
      from jsonb_each(r.value) e(k, v)
     where k in ('res','cri','pro','col','emp')
       and (v = 'null'::jsonb or (jsonb_typeof(v) = 'number' and v::numeric between 0 and 10));
    select count(*) into muda from jsonb_each(depois) d where d.value is distinct from antes -> d.key;
    if muda > 0 then
      update avaliacoes set notas = depois, aprovada = false
       where avaliador_id = eu and avaliado_id = r.key::uuid and ciclo_id = c and tipo = 'equipe';
      n := n + muda;
    end if;
  end loop;
  insert into balizamento (ciclo_id, lider_id, ajustado_em) values (c, eu, now())
    on conflict (ciclo_id, lider_id) do update set ajustado_em = now();
  return n;
end $$;

-- Aprovar ou desfazer a aprovação de uma ou mais notas
create or replace function public.bal_aprovar(pessoas uuid[], ok boolean) returns integer
language plpgsql security definer set search_path = public as $$
declare eu uuid := meu_id(); c uuid := ciclo_atual(); n int;
begin
  perform bal_guarda(eu, c);
  perform set_config('rede360.balizamento', 'on', true);
  update avaliacoes set aprovada = ok
   where avaliador_id = eu and ciclo_id = c and tipo = 'equipe' and guardada
     and avaliado_id = any(pessoas) and aprovada is distinct from ok;
  get diagnostics n = row_count;
  return n;
end $$;

-- Envio final: só com toda a equipe avaliada e todas as notas aprovadas
create or replace function public.bal_enviar() returns integer
language plpgsql security definer set search_path = public as $$
declare eu uuid := meu_id(); c uuid := ciclo_atual(); falta int; n int;
begin
  perform bal_guarda(eu, c);
  select count(*) into falta from profiles p join matrizes m on m.id = p.matriz_id
   where m.lider_id = eu and p.id <> eu
     and not exists (select 1 from avaliacoes a where a.ciclo_id = c and a.avaliador_id = eu
                     and a.avaliado_id = p.id and a.tipo = 'equipe' and a.aprovada);
  if falta > 0 then raise exception 'Ainda há % pessoa(s) sem avaliação ou sem aprovação.', falta; end if;
  perform set_config('rede360.balizamento', 'on', true);
  update avaliacoes set guardada = false
   where avaliador_id = eu and ciclo_id = c and tipo = 'equipe' and guardada;
  get diagnostics n = row_count;
  insert into balizamento (ciclo_id, lider_id, enviado_em) values (c, eu, now())
    on conflict (ciclo_id, lider_id) do update set enviado_em = now();
  return n;
end $$;

-- ---------- 3. Resultados ----------
-- Avaliações recebidas por pessoa, sem identificar quem avaliou.
-- Colaborador e líder só veem na etapa 3; o RH vê sempre.
-- Grupo (rede, pares, equipe do líder) com menos de 2 respostas fica oculto, exceto para o RH.
create or replace function public.avaliacoes_recebidas(pessoas uuid[])
returns table (pessoa uuid, tipo text, notas jsonb, comentarios jsonb, comentario text, oculta boolean)
language plpgsql stable security definer set search_path = public as $$
declare rh boolean := is_admin();
begin
  if not rh and coalesce(etapa_atual(), '') <> 'encerrado' then return; end if;
  return query
  with base as (
    select a.avaliado_id, a.tipo, a.notas, a.comentarios_criterio, a.comentario,
           count(*) over (partition by a.avaliado_id, a.tipo) n
      from avaliacoes a
     where a.avaliado_id = any(pessoas) and a.ciclo_id = ciclo_atual() and not a.guardada
       and pode_ver_resultado(a.avaliado_id)
       and (a.tipo <> 'auto' or a.avaliador_id = a.avaliado_id))
  select b.avaliado_id, b.tipo,
         case when x.oc then null else b.notas end,
         case when x.oc then null else b.comentarios_criterio end,
         case when x.oc then null else b.comentario end,
         x.oc
    from base b cross join lateral (select (not rh and b.tipo not in ('equipe','auto') and b.n < 2) oc) x
   order by random();
end $$;

-- Médias por cargo (para a comparação "acima/abaixo do cargo")
create or replace function public.medias_cargo(exceto uuid default null)
returns table (cargo text, criterio text, media numeric, pessoas integer)
language sql stable security definer set search_path = public as $$
  with por_pessoa as (
    select p.id, p.cargo, kv.key crit, avg(kv.value::numeric) m
      from avaliacoes a join profiles p on p.id = a.avaliado_id
     cross join lateral jsonb_each_text(a.notas) kv
     where a.ciclo_id = ciclo_atual() and a.tipo <> 'auto' and not a.guardada
       and kv.value is not null and p.id is distinct from exceto
       and (is_admin() or etapa_atual() = 'encerrado')
     group by p.id, p.cargo, kv.key)
  select por_pessoa.cargo, crit, round(avg(m), 2), count(distinct id)::int from por_pessoa group by por_pessoa.cargo, crit;
$$;

-- As funções antigas continuam existindo, agora sem as notas guardadas e respeitando a etapa
create or replace function public.resultado_pessoa(pessoa uuid)
returns table (criterio text, media numeric, respostas integer, ocultas integer)
language plpgsql stable security definer set search_path = public as $$
begin
  if not pode_ver_resultado(pessoa) then raise exception 'Sem permissão'; end if;
  if not is_admin() and coalesce(etapa_atual(), '') <> 'encerrado' then return; end if;
  return query
  with r as (select a.tipo, a.notas from avaliacoes a where a.avaliado_id = pessoa and a.ciclo_id = ciclo_atual() and a.tipo <> 'auto' and not a.guardada),
       g as (select r.tipo, count(*)::int n from r group by r.tipo),
       vis as (select r.* from r join g on g.tipo = r.tipo where is_admin() or g.tipo = 'equipe' or g.n >= 2)
  select kv.key, round(avg(kv.value::numeric), 2),
         (select count(*)::int from vis), (select count(*)::int from r) - (select count(*)::int from vis)
    from vis cross join lateral jsonb_each_text(vis.notas) kv
   where kv.value is not null
   group by kv.key;
end $$;

create or replace function public.comentarios_pessoa(pessoa uuid)
returns table (geral text, por_criterio jsonb)
language plpgsql stable security definer set search_path = public as $$
begin
  if not pode_ver_resultado(pessoa) then raise exception 'Sem permissão'; end if;
  if not is_admin() and coalesce(etapa_atual(), '') <> 'encerrado' then return; end if;
  return query
  select a.comentario, a.comentarios_criterio from avaliacoes a
   where a.avaliado_id = pessoa and a.ciclo_id = ciclo_atual() and a.tipo <> 'auto' and not a.guardada
     and (is_admin() or a.tipo = 'equipe' or (select count(*) from avaliacoes b
          where b.avaliado_id = a.avaliado_id and b.ciclo_id = a.ciclo_id and b.tipo = a.tipo and not b.guardada) >= 2)
   order by random();
end $$;

-- Líder: tamanho da rede de cada pessoa da equipe (para "Alterar a rede dos meus colaboradores")
create or replace function public.rede_equipe()
returns table (pessoa uuid, conexoes integer, pendentes integer)
language sql stable security definer set search_path = public as $$
  select p.id,
    (select count(*)::int from convites c where c.ciclo_id = ciclo_atual() and c.status = 'aceito' and (c.de_id = p.id or c.para_id = p.id)),
    (select count(*)::int from convites c where c.ciclo_id = ciclo_atual() and c.status in ('aguardando_gestor','pendente') and (c.de_id = p.id or c.para_id = p.id))
  from profiles p join matrizes m on m.id = p.matriz_id
  where m.lider_id = meu_id() and p.id <> meu_id();
$$;

-- ---------- 4. Mudança de etapa (RH) ----------
create or replace function public.mudar_etapa(nova text) returns void
language plpgsql security definer set search_path = public as $$
declare c uuid := ciclo_atual();
begin
  if not is_admin() then raise exception 'Só o RH pode mudar a etapa.'; end if;
  if nova not in ('rede','avaliacao','encerrado') then raise exception 'Etapa inválida.'; end if;
  update ciclos set etapa = nova where id = c;
  if nova <> 'rede' then
    update convites set status = 'expirado' where ciclo_id = c and status in ('aguardando_gestor','pendente');
  end if;
end $$;

-- ---------- Permissões das funções ----------
revoke execute on function public.bal_ajustar(jsonb), public.bal_aprovar(uuid[], boolean), public.bal_enviar(),
  public.bal_guarda(uuid, uuid), public.avaliacoes_recebidas(uuid[]), public.medias_cargo(uuid),
  public.resultado_pessoa(uuid), public.comentarios_pessoa(uuid), public.rede_equipe(), public.mudar_etapa(text),
  public.guardar_nota_lider(), public.carimbar_meta() from public, anon;
revoke execute on function public.bal_guarda(uuid, uuid), public.guardar_nota_lider(), public.carimbar_meta() from authenticated;
grant execute on function public.bal_ajustar(jsonb), public.bal_aprovar(uuid[], boolean), public.bal_enviar(),
  public.avaliacoes_recebidas(uuid[]), public.medias_cargo(uuid), public.resultado_pessoa(uuid),
  public.comentarios_pessoa(uuid), public.rede_equipe(), public.mudar_etapa(text) to authenticated;

-- ---------- Ciclo 2026 ----------
insert into public.ciclos (nome, etapa, rede_inicio, rede_dias)
select 'Ciclo 2026', 'rede', current_date, 40
 where not exists (select 1 from public.ciclos where ativo);
