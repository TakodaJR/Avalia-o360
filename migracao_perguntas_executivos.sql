-- Migração: novas perguntas do Feedback 360 e cargo "Executivos"
-- Rodar no SQL Editor do Supabase (projeto já criado com o schema anterior).
begin;
alter table public.profiles  drop constraint if exists profiles_cargo_check;
alter table public.profiles  add  constraint profiles_cargo_check check (cargo in ('auxiliar','analista','especialista','lideranca','executivo'));
alter table public.perguntas drop constraint if exists perguntas_cargo_check;
alter table public.perguntas add  constraint perguntas_cargo_check check (cargo in ('auxiliar','analista','especialista','lideranca','executivo'));
delete from public.perguntas;
insert into public.perguntas (cargo, criterio, nivel, titulo, texto) values
 ('auxiliar','res',5,'Resiliência e Comprometimento','Mantém o foco nas tarefas mesmo diante de dificuldades, demonstrando comprometimento com suas entregas e disposição para aprender.'),
 ('auxiliar','cri',4,'Inovação e Agilidade','Sugere melhorias práticas para facilitar o trabalho e demonstra abertura e agilidade na adaptação a mudanças.'),
 ('auxiliar','pro',3,'Protagonismo e Excelência','Assume responsabilidade pela qualidade de suas entregas, tomando iniciativa para identificar problemas e buscar soluções dentro de sua autonomia.'),
 ('auxiliar','col',2,'Colaboração e Inclusão','Colabora com colegas de diferentes áreas e perfis, respeitando as diferenças e contribuindo para um ambiente inclusivo.'),
 ('auxiliar','emp',1,'Orientação ao Cliente','Atua com atenção e cortesia, buscando compreender as necessidades dos clientes internos e externos e realizando suas atividades de acordo com suas expectativas.'),
 ('analista','res',5,'Resiliência e Comprometimento','Mantém o foco e o comprometimento com os resultados mesmo diante de desafios, demonstrando persistência e equilíbrio em situações de pressão.'),
 ('analista','cri',4,'Inovação e Agilidade','Propõe e testa soluções práticas para melhorar processos e resolver problemas, contribuindo para sua implementação de forma ágil.'),
 ('analista','pro',3,'Protagonismo e Excelência','Identifica problemas e oportunidades de melhoria, tomando iniciativa e assumindo responsabilidade pela qualidade das entregas e pelos resultados do time.'),
 ('analista','col',2,'Colaboração e Inclusão','Colabora de forma aberta com colegas de diferentes origens e pontos de vista, respeitando as diferenças e contribuindo para um ambiente de trabalho inclusivo.'),
 ('analista','emp',1,'Orientação ao Cliente','Compreende as necessidades dos clientes internos e externos, propondo soluções que contribuam para sua satisfação e para a qualidade do atendimento.'),
 ('especialista','res',5,'Resiliência e Comprometimento','Enfrenta desafios técnicos e organizacionais com equilíbrio e perseverança, mantendo qualidade e consistência mesmo sob pressão ou em cenários de incerteza.'),
 ('especialista','cri',4,'Inovação e Agilidade','Desenvolve soluções inovadoras para desafios complexos, utilizando a experimentação e a implementação ágil para gerar melhorias consistentes.'),
 ('especialista','pro',3,'Protagonismo e Excelência','Antecipa-se a riscos e oportunidades, assumindo responsabilidade pela implementação de soluções que elevem a qualidade e a eficiência dos resultados.'),
 ('especialista','col',2,'Colaboração e Inclusão','Compartilha conhecimento e valoriza diferentes perspectivas, contribuindo para decisões coletivas e promovendo um ambiente inclusivo e de aprendizado.'),
 ('especialista','emp',1,'Orientação ao Cliente','Utiliza seu conhecimento técnico para compreender e antecipar as necessidades dos clientes, desenvolvendo soluções que gerem valor e melhorem sua experiência.'),
 ('lideranca','res',5,'Resiliência e Comprometimento','Conduz e mobiliza a equipe diante de desafios, mantendo o equilíbrio e o comprometimento com os resultados.'),
 ('lideranca','cri',4,'Inovação e Agilidade','Estimula a equipe a pensar além das soluções convencionais, incentivando a experimentação e a implementação ágil de melhorias.'),
 ('lideranca','pro',3,'Protagonismo e Excelência','Assume responsabilidade pelos resultados da área, antecipando riscos e oportunidades e promovendo uma cultura de excelência e mentalidade de dono na equipe.'),
 ('lideranca','col',2,'Colaboração e Inclusão','Promove a colaboração entre pessoas e áreas, valoriza diferentes perspectivas e assegura um ambiente de respeito, inclusão e participação.'),
 ('lideranca','emp',1,'Orientação ao Cliente','Orienta a equipe para compreender e atender às necessidades dos clientes, promovendo a qualidade das entregas e a melhoria contínua da experiência do cliente.'),
 ('executivo','res',5,'Resiliência e Comprometimento','Conduz a organização diante de adversidades e cenários de incerteza, demonstrando equilíbrio, capacidade de adaptação e comprometimento com os objetivos estratégicos.'),
 ('executivo','cri',4,'Inovação e Agilidade','Promove a inovação com visão estratégica, incentivando a experimentação, a agilidade na execução e soluções que impulsionem o crescimento do negócio.'),
 ('executivo','pro',3,'Protagonismo e Excelência','Atua com mentalidade de dono, antecipando riscos e oportunidades, tomando decisões responsáveis e promovendo a excelência e a sustentabilidade dos resultados do negócio.'),
 ('executivo','col',2,'Colaboração e Inclusão','Promove uma cultura de diversidade, inclusão e colaboração entre áreas e lideranças, valorizando diferentes perspectivas e priorizando os interesses da organização.'),
 ('executivo','emp',1,'Orientação ao Cliente','Coloca o cliente no centro das decisões estratégicas, promovendo uma cultura orientada à sua satisfação, à geração de valor e à construção de relacionamentos sustentáveis.');
commit;
