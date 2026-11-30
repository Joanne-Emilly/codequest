begin;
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
