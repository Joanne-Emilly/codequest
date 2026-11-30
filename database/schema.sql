-- Run once on an empty CodeQuest Supabase project. Access roles and class rosters
-- are provisioned by a trusted administrator through SQL or the dashboard.
begin;
create schema codequest_private;
revoke all on schema codequest_private from public, anon, authenticated;

create table public.cq_teachers (
  user_id uuid primary key references auth.users on delete cascade
);
create table public.cq_classes (
  id bigint generated always as identity primary key,
  name text not null,
  teacher_id uuid not null references public.cq_teachers on delete cascade
);
create table public.cq_enrollments (
  class_id bigint references public.cq_classes on delete cascade,
  student_id uuid references auth.users on delete cascade,
  display_name text not null check(length(display_name) between 1 and 80),
  primary key(class_id,student_id)
);
create table public.cq_progress (
  student_id uuid primary key references auth.users on delete cascade,
  stage integer not null default 0 check(stage between 0 and 32),
  xp integer not null default 0 check(xp>=0)
);
create table public.cq_attempts (
  id bigint generated always as identity primary key,
  student_id uuid not null references auth.users on delete cascade,
  stage integer not null check(stage between 0 and 31),
  response jsonb not null,
  correct boolean not null,
  awarded_xp integer not null default 0,
  created_at timestamptz not null default now()
);
create index on public.cq_attempts(student_id,created_at);
create index on public.cq_enrollments(student_id);
create index on public.cq_classes(teacher_id);

alter table public.cq_teachers enable row level security;
alter table public.cq_classes enable row level security;
alter table public.cq_enrollments enable row level security;
alter table public.cq_progress enable row level security;
alter table public.cq_attempts enable row level security;
revoke all on public.cq_teachers, public.cq_classes, public.cq_enrollments, public.cq_progress, public.cq_attempts from anon, authenticated, public;
grant select on public.cq_teachers, public.cq_classes, public.cq_enrollments, public.cq_progress, public.cq_attempts to authenticated;
create policy cq_teacher_read on public.cq_teachers for select to authenticated using(user_id=(select auth.uid()));
create policy cq_owned_classes on public.cq_classes for select to authenticated using(teacher_id=(select auth.uid()));
create policy cq_roster_read on public.cq_enrollments for select to authenticated using(student_id=(select auth.uid()) or exists(select 1 from public.cq_classes c where c.id=class_id));
create policy cq_progress_read on public.cq_progress for select to authenticated using(student_id=(select auth.uid()) or exists(select 1 from public.cq_enrollments e join public.cq_classes c on c.id=e.class_id where e.student_id=cq_progress.student_id));
create policy cq_attempt_read on public.cq_attempts for select to authenticated using(student_id=(select auth.uid()) or exists(select 1 from public.cq_enrollments e join public.cq_classes c on c.id=e.class_id where e.student_id=cq_attempts.student_id));

create table codequest_private.activities(
  stage integer primary key, expected jsonb not null, reward integer not null
);
insert into codequest_private.activities values
 (0,'true',5),(1,'1',10),(2,'0',30),(3,'"12"',0),
 (4,'true',5),(5,'2',10),(6,'1',30),(7,'"25"',0),
 (8,'true',5),(9,'2',10),(10,'1',30),(11,'"Preparar\nTestar\nApresentar"',0),
 (12,'true',5),
 (13,'1',10),
 (14,'2',30),
 (15,'"2"',0),
 (16,'true',5),
 (17,'2',10),
 (18,'0',30),
 (19,'"13\n5"',0),
 (20,'true',5),
 (21,'1',10),
 (22,'2',30),
 (23,'"2 1"',0),
 (24,'true',5),
 (25,'0',10),
 (26,'1',30),
 (27,'"13"',0),
 (28,'true',5),
 (29,'2',10),
 (30,'0',30),
 (31,'"Laboratório aberto\nLaboratório fechado\nLaboratório aberto"',0);
-- Practice outputs are formative. Never credit competitive XP for a browser result.
alter table public.cq_progress add column ed_stage integer not null default 0 check(ed_stage between 0 and 36);
alter table public.cq_attempts drop constraint cq_attempts_stage_check, add constraint cq_attempts_stage_check check(stage between 0 and 67);
insert into codequest_private.activities values
 (32,'true',5),
 (33,'1',10),
 (34,'0',30),
 (35,'"5 9"',0),
 (36,'true',5),
 (37,'1',10),
 (38,'2',30),
 (39,'"12 21"',0),
 (40,'true',5),
 (41,'2',10),
 (42,'0',30),
 (43,'"Sol\nLua"',0),
 (44,'true',5),
 (45,'1',10),
 (46,'2',30),
 (47,'"4 9 13"',0),
 (48,'true',5),
 (49,'0',10),
 (50,'1',30),
 (51,'"1 2 3 6 8"',0),
 (52,'true',5),
 (53,'1',10),
 (54,'2',30),
 (55,'"2"',0),
 (56,'true',5),
 (57,'0',10),
 (58,'1',30),
 (59,'"8 3 6"',0),
 (60,'true',5),
 (61,'1',10),
 (62,'2',30),
 (63,'"2 2"',0),
 (64,'true',5),
 (65,'1',10),
 (66,'2',30),
 (67,'"A B C D"',0);
create function public.cq_submit(p_stage integer, p_answer jsonb)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
  uid uuid := auth.uid();
  current_stage integer;
  total_xp integer;
  expected_answer jsonb;
  is_correct boolean;
  reward integer;
begin
  if uid is null then raise exception 'Entre na sua conta.'; end if;
  if p_stage is null or p_stage not between 0 and 67 or p_answer is null or octet_length(p_answer::text)>65536 then
    raise exception 'Atividade ou resposta inválida.';
  end if;
  insert into public.cq_progress(student_id) values(uid) on conflict do nothing;
  select case when p_stage >= 32 then p.ed_stage + 32 else p.stage end,p.xp into current_stage,total_xp from public.cq_progress p where p.student_id=uid for update;
  if p_stage > current_stage then raise exception 'Conclua a etapa anterior.'; end if;
  select a.expected,a.reward into expected_answer,reward from codequest_private.activities a where a.stage=p_stage;
  if p_stage % 4 = 3 then
    is_correct := jsonb_typeof(p_answer)='object' and jsonb_typeof(p_answer->'code')='string'
      and length(btrim(p_answer->>'code'))>0 and jsonb_typeof(p_answer->'output')='string'
      and rtrim(replace(p_answer->>'output', E'\r\n', E'\n'), E'\n')=(expected_answer#>>'{}');
  else
    is_correct := p_answer=expected_answer;
  end if;
  is_correct := coalesce(is_correct,false);
  if is_correct and p_stage=current_stage then
    current_stage := current_stage + 1;
    total_xp := total_xp + reward;
    update public.cq_progress set stage=case when p_stage < 32 then current_stage else stage end, ed_stage=case when p_stage >= 32 then current_stage-32 else ed_stage end,xp=total_xp where student_id=uid;
  else
    reward := 0;
  end if;
  insert into public.cq_attempts(student_id,stage,response,correct,awarded_xp) values(uid,p_stage,p_answer,is_correct,reward);
  return jsonb_build_object('correct',is_correct,'stage',case when p_stage >= 32 then current_stage-32 else current_stage end,'xp',total_xp);
end;
$$;

create function public.cq_teacher_report()
returns table(student_id uuid, display_name text, class_name text,stage integer,xp integer,attempts bigint,correct_attempts bigint,last_activity timestamptz)
language sql stable security invoker set search_path='' as $$
  select e.student_id,e.display_name,c.name,coalesce(p.stage+p.ed_stage,0),coalesce(p.xp,0),
    count(a.id),count(a.id) filter(where a.correct),max(a.created_at)
  from public.cq_classes c join public.cq_enrollments e on e.class_id=c.id
  left join public.cq_progress p on p.student_id=e.student_id
  left join public.cq_attempts a on a.student_id=e.student_id
  where c.teacher_id=auth.uid()
  group by c.id,c.name,e.student_id,e.display_name,p.stage,p.ed_stage,p.xp order by c.name,e.display_name;
$$;
revoke all on function public.cq_submit(integer,jsonb),public.cq_teacher_report() from public,anon;
grant execute on function public.cq_submit(integer,jsonb),public.cq_teacher_report() to authenticated;
alter table public.cq_progress add column extra_stages integer[] not null default array_fill(0,array[9]);
alter table public.cq_attempts drop constraint cq_attempts_stage_check, add constraint cq_attempts_stage_check check(stage between 0 and 103);
insert into codequest_private.activities values
 (68,'true',5),
 (69,'1',10),
 (70,'2',30),
 (71,'"False\nTrue\nTrue"',0),
 (72,'true',5),
 (73,'2',10),
 (74,'0',30),
 (75,'"Lia\nBia"',0),
 (76,'true',5),
 (77,'1',10),
 (78,'2',30),
 (79,'"3"',0),
 (80,'true',5),
 (81,'0',10),
 (82,'1',30),
 (83,'"False\nTrue"',0),
 (84,'true',5),
 (85,'1',10),
 (86,'0',30),
 (87,'"12\n14"',0),
 (88,'true',5),
 (89,'1',10),
 (90,'2',30),
 (91,'"9"',0),
 (92,'true',5),
 (93,'1',10),
 (94,'2',30),
 (95,'"0\n1\n1\n0"',0),
 (96,'true',5),
 (97,'1',10),
 (98,'0',30),
 (99,'"Open the file.\nTry again."',0),
 (100,'true',5),
 (101,'2',10),
 (102,'1',30),
 (103,'"80"',0);
create or replace function public.cq_submit(p_stage integer, p_answer jsonb)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
  uid uuid := auth.uid();
  slot integer := (p_stage-68)/4+1;
  current_stage integer;
  total_xp integer;
  expected_answer jsonb;
  is_correct boolean;
  reward integer;
begin
  if uid is null then raise exception 'Entre na sua conta.'; end if;
  if p_stage is null or p_stage not between 0 and 103 or p_answer is null or octet_length(p_answer::text)>65536 then
    raise exception 'Atividade ou resposta inválida.';
  end if;
  insert into public.cq_progress(student_id) values(uid) on conflict do nothing;
  select case when p_stage >= 68 then 68+4*(slot-1)+p.extra_stages[slot] when p_stage >= 32 then p.ed_stage + 32 else p.stage end,p.xp into current_stage,total_xp from public.cq_progress p where p.student_id=uid for update;
  if p_stage > current_stage then raise exception 'Conclua a etapa anterior.'; end if;
  select a.expected,a.reward into expected_answer,reward from codequest_private.activities a where a.stage=p_stage;
  if p_stage % 4 = 3 then
    is_correct := jsonb_typeof(p_answer)='object' and jsonb_typeof(p_answer->'code')='string'
      and length(btrim(p_answer->>'code'))>0 and jsonb_typeof(p_answer->'output')='string'
      and rtrim(replace(p_answer->>'output', E'\r\n', E'\n'), E'\n')=(expected_answer#>>'{}');
  else
    is_correct := p_answer=expected_answer;
  end if;
  is_correct := coalesce(is_correct,false);
  if is_correct and p_stage=current_stage then
    current_stage := current_stage + 1;
    total_xp := total_xp + reward;
    update public.cq_progress set stage=case when p_stage < 32 then current_stage else stage end, ed_stage=case when p_stage between 32 and 67 then current_stage-32 else ed_stage end,xp=total_xp where student_id=uid;
    if p_stage >= 68 then
      update public.cq_progress set extra_stages[slot]=current_stage-(68+4*(slot-1)) where student_id=uid;
    end if;
  else
    reward := 0;
  end if;
  insert into public.cq_attempts(student_id,stage,response,correct,awarded_xp) values(uid,p_stage,p_answer,is_correct,reward);
  return jsonb_build_object('correct',is_correct,'stage',case when p_stage >= 68 then current_stage-(68+4*(slot-1)) when p_stage >= 32 then current_stage-32 else current_stage end,'xp',total_xp);
end;
$$;

create or replace function public.cq_teacher_report()
returns table(student_id uuid, display_name text, class_name text,stage integer,xp integer,attempts bigint,correct_attempts bigint,last_activity timestamptz)
language sql stable security invoker set search_path='' as $$
  select e.student_id,e.display_name,c.name,coalesce(p.stage+p.ed_stage+(select sum(n)::integer from unnest(p.extra_stages) n),0),coalesce(p.xp,0),
    count(a.id),count(a.id) filter(where a.correct),max(a.created_at)
  from public.cq_classes c join public.cq_enrollments e on e.class_id=c.id
  left join public.cq_progress p on p.student_id=e.student_id
  left join public.cq_attempts a on a.student_id=e.student_id
  where c.teacher_id=auth.uid()
  group by c.id,c.name,e.student_id,e.display_name,p.stage,p.ed_stage,p.extra_stages,p.xp order by c.name,e.display_name;
$$;
alter table public.cq_attempts drop constraint cq_attempts_stage_check, add constraint cq_attempts_stage_check check(stage between 0 and 131);
insert into codequest_private.activities values
 (104,'true',5),
 (105,'1',10),
 (106,'0',30),
 (107,'"1 | Lia\n2 | Rui\n3 | Bia"',0),
 (108,'true',5),
 (109,'2',10),
 (110,'1',30),
 (111,'"Laboratório"',0),
 (112,'true',5),
 (113,'0',10),
 (114,'1',30),
 (115,'"id | INTEGER | 1 | 0\ntitulo | TEXT | 0 | 1"',0),
 (116,'true',5),
 (117,'1',10),
 (118,'0',30),
 (119,'"1 | Lia | 2A\n2 | Rui | 2A\n3 | Bia | 2A\n4 | Ivo | 1A"',0),
 (120,'true',5),
 (121,'1',10),
 (122,'2',30),
 (123,'"Bia\nLia"',0),
 (124,'true',5),
 (125,'2',10),
 (126,'0',30),
 (127,'"Lia | Laboratório\nRui | Biblioteca\nBia | Laboratório"',0),
 (128,'true',5),
 (129,'1',10),
 (130,'2',30),
 (131,'"1A | 1\n2A | 2\n3A | 0"',0);
create or replace function public.cq_submit(p_stage integer, p_answer jsonb)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
  uid uuid := auth.uid();
  slot integer := case when p_stage >= 104 then 2 else (p_stage-68)/4+1 end;
  base integer := case when p_stage >= 104 then 100 when p_stage >= 68 then 68+4*(slot-1) when p_stage >= 32 then 32 else 0 end;
  current_stage integer;
  total_xp integer;
  expected_answer jsonb;
  is_correct boolean;
  reward integer;
begin
  if uid is null then raise exception 'Entre na sua conta.'; end if;
  if p_stage is null or p_stage not between 0 and 131 or p_answer is null or octet_length(p_answer::text)>65536 then
    raise exception 'Atividade ou resposta inválida.';
  end if;
  insert into public.cq_progress(student_id) values(uid) on conflict do nothing;
  select case when p_stage >= 68 then base+p.extra_stages[slot] when p_stage >= 32 then p.ed_stage + 32 else p.stage end,p.xp into current_stage,total_xp from public.cq_progress p where p.student_id=uid for update;
  if p_stage > current_stage then raise exception 'Conclua a etapa anterior.'; end if;
  select a.expected,a.reward into expected_answer,reward from codequest_private.activities a where a.stage=p_stage;
  if p_stage % 4 = 3 then
    is_correct := jsonb_typeof(p_answer)='object' and jsonb_typeof(p_answer->'code')='string'
      and length(btrim(p_answer->>'code'))>0 and jsonb_typeof(p_answer->'output')='string'
      and rtrim(replace(p_answer->>'output', E'\r\n', E'\n'), E'\n')=(expected_answer#>>'{}');
  else
    is_correct := p_answer=expected_answer;
  end if;
  is_correct := coalesce(is_correct,false);
  if is_correct and p_stage=current_stage then
    current_stage := current_stage + 1;
    total_xp := total_xp + reward;
    update public.cq_progress set stage=case when p_stage < 32 then current_stage else stage end, ed_stage=case when p_stage between 32 and 67 then current_stage-32 else ed_stage end,xp=total_xp where student_id=uid;
    if p_stage >= 68 then
      update public.cq_progress set extra_stages[slot]=current_stage-base where student_id=uid;
    end if;
  else
    reward := 0;
  end if;
  insert into public.cq_attempts(student_id,stage,response,correct,awarded_xp) values(uid,p_stage,p_answer,is_correct,reward);
  return jsonb_build_object('correct',is_correct,'stage',case when p_stage >= 68 then current_stage-base when p_stage >= 32 then current_stage-32 else current_stage end,'xp',total_xp);
end;
$$;

commit;
