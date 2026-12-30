-- Migration founder_os_initiatives_wbr_kind (NOT YET APPLIED to project joogjxthmtndysxvkyov).
-- Executive Initiatives also takes the founders' Weekly Business Review call: kind 'wbr'.
-- Apply it in the Supabase SQL editor or with apply_migration before importing a call with --kind wbr;
-- until then os_init_ingest and os_init_save refuse that kind.
alter table public.os_init_tasks drop constraint os_init_tasks_kind_check;
alter table public.os_init_tasks add constraint os_init_tasks_kind_check
  check (kind = any (array['performance'::text, 'creative'::text, 'morning'::text, 'wbr'::text, 'other'::text]));

create or replace function public.os_init_save(p_token text, p_board text, p_task jsonb)
 returns jsonb
 language plpgsql
 security definer
 set search_path to ''
as $function$
declare who text := public.os__init_who(p_token, null, p_board); v_id uuid; v_due date; v_pri text := nullif(p_task->>'priority','');
begin
  if who is null or who = 'share' then return jsonb_build_object('ok', false, 'error', 'signed_out'); end if;
  if length(trim(coalesce(p_task->>'title',''))) = 0 then return jsonb_build_object('ok', false, 'error', 'no_title'); end if;
  begin v_due := nullif(p_task->>'due','')::date; exception when others then return jsonb_build_object('ok', false, 'error', 'bad_date'); end;
  if coalesce(p_task->>'progress','Not started') not in ('Not started','In progress','Blocked','Done') then return jsonb_build_object('ok', false, 'error', 'bad_value'); end if;
  if coalesce(nullif(p_task->>'kind',''),'other') not in ('performance','creative','morning','wbr','other') then return jsonb_build_object('ok', false, 'error', 'bad_value'); end if;
  if v_pri is not null and v_pri not in ('High','Medium','Low') then return jsonb_build_object('ok', false, 'error', 'bad_value'); end if;
  if nullif(p_task->>'id','') is null then
    insert into public.os_init_tasks(board, call_id, kind, title, owner, due, progress, note, priority, priority_why, updated_by)
    values (p_board, nullif(p_task->>'call_id',''), coalesce(nullif(p_task->>'kind',''),'other'), left(trim(p_task->>'title'),300),
            left(trim(coalesce(p_task->>'owner','')),120), v_due, coalesce(p_task->>'progress','Not started'),
            left(coalesce(p_task->>'note',''),1000), v_pri, case when v_pri is null then '' else 'Set by ' || who end, who)
    returning id into v_id;
  else
    update public.os_init_tasks set title = left(trim(p_task->>'title'),300), owner = left(trim(coalesce(p_task->>'owner','')),120),
      due = v_due, progress = coalesce(p_task->>'progress', progress), note = left(coalesce(p_task->>'note',''),1000),
      priority_why = case when v_pri is distinct from priority then case when v_pri is null then '' else 'Set by ' || who end else priority_why end,
      priority = v_pri, updated_at = now(), updated_by = who
    where id = (p_task->>'id')::uuid and board = p_board returning id into v_id;
    if v_id is null then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  end if;
  return jsonb_build_object('ok', true, 'id', v_id);
end $function$;
