begin;
create table public.cq_skill(code text primary key, wording text not null, source text not null);
create table public.cq_alignment(
 id text primary key, track text not null, unit text not null, activity text not null,
 skill text not null references public.cq_skill, unique(track,unit,activity,skill)
);
insert into public.cq_skill values ('EM13CO12','Produzir, analisar, gerir e compartilhar informações a partir de dados, utilizando princípios de ciência de dados.','Computação — Ensino Médio, p. 66–67');
insert into public.cq_alignment values ('reservas','Banco de Dados','Projeto final da secretaria','Relatório de reservas','EM13CO12');
create table public.cq_evidence(
 id uuid primary key, alignment text not null references public.cq_alignment, student_id uuid not null default auth.uid() references auth.users,
 query_text text not null check(length(trim(query_text)) between 1 and 12000),
 result_text text not null check(length(result_text) between 1 and 5000),
 explanation text not null check(length(trim(explanation)) between 1 and 5000),
 created_at timestamptz not null default now()
);
create index cq_evidence_history on public.cq_evidence(student_id,alignment,created_at);
create table public.cq_feedback(
 evidence_id uuid primary key references public.cq_evidence, teacher_id uuid not null default auth.uid() references auth.users,
 construction text not null check(construction in ('Autonomia','Apoio')),
 interpretation text not null check(interpretation in ('Autonomia','Apoio')),
 note text not null check(length(trim(note)) between 1 and 3000),
 retry text not null check(length(trim(retry)) between 1 and 3000), created_at timestamptz not null default now()
);
alter table public.cq_skill enable row level security;
alter table public.cq_alignment enable row level security;
alter table public.cq_evidence enable row level security;
alter table public.cq_feedback enable row level security;
revoke all on public.cq_skill,public.cq_alignment,public.cq_evidence,public.cq_feedback from public,anon,authenticated;
grant select on public.cq_skill,public.cq_alignment,public.cq_evidence,public.cq_feedback to authenticated;
grant insert(id,alignment,query_text,result_text,explanation) on public.cq_evidence to authenticated;
grant insert(evidence_id,construction,interpretation,note,retry) on public.cq_feedback to authenticated;
create policy skill_read on public.cq_skill for select to authenticated using(true);
create policy alignment_read on public.cq_alignment for select to authenticated using(true);
create policy own_submission on public.cq_evidence for insert to authenticated with check(student_id=auth.uid());
create policy evidence_visibility on public.cq_evidence for select to authenticated using(student_id=auth.uid() or exists
(select 1 from public.cq_enrollments e join public.cq_classes c on c.id=e.class_id where e.student_id=cq_evidence.student_id and c.teacher_id=auth.uid()));
create policy feedback_visibility on public.cq_feedback for select to authenticated using(exists(select 1 from public.cq_evidence e where e.id=evidence_id));
create policy assess_own_class on public.cq_feedback for insert to authenticated with check(teacher_id=auth.uid() and exists
(select 1 from public.cq_evidence e join public.cq_enrollments n on n.student_id=e.student_id join public.cq_classes c on c.id=n.class_id where e.id=evidence_id and c.teacher_id=auth.uid()));
commit;
