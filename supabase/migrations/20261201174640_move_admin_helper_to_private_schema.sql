-- Keep the admin authorization helper outside the exposed public API schema.
-- RLS policies retain their function dependency when ALTER FUNCTION moves the same function OID.
create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated, service_role;

alter function public.is_treino_admin() set schema private;
revoke all on function private.is_treino_admin() from public, anon;
grant execute on function private.is_treino_admin() to authenticated, service_role;

-- These invoker functions call the helper by name; update them to the private schema.
create or replace function public.admin_assign_workout_plan(
  p_plan_id uuid,
  p_student_ids uuid[]
) returns integer
language plpgsql
security invoker
set search_path = public, auth, pg_temp
as $function$
declare
  v_student_id uuid;
  v_assigned integer := 0;
begin
  if not private.is_treino_admin() then
    raise exception 'not_authorized' using errcode = '42501';
  end if;
  if p_plan_id is null or p_student_ids is null
     or cardinality(p_student_ids) < 1 or cardinality(p_student_ids) > 100 then
    raise exception 'invalid_assignment';
  end if;
  if not exists (select 1 from public.workout_plans where id=p_plan_id) then
    raise exception 'plan_not_found';
  end if;
  for v_student_id in select distinct unnest(p_student_ids)
  loop
    if not exists (
      select 1 from public.profiles p
      where p.id=v_student_id and p.account_status='active' and p.email_verified_at is not null
    ) then
      raise exception 'active_verified_student_required';
    end if;
  end loop;
  for v_student_id in select distinct unnest(p_student_ids)
  loop
    update public.workout_assignments set status='removed'
    where student_id=v_student_id and status='active';
    insert into public.workout_assignments(plan_id,student_id,assigned_by,status)
    values(p_plan_id,v_student_id,auth.uid(),'active');
    v_assigned := v_assigned + 1;
  end loop;
  return v_assigned;
end;
$function$;

create or replace function public.admin_remove_workout_assignment(p_assignment_id uuid)
returns void
language plpgsql
security invoker
set search_path = public, auth, pg_temp
as $function$
begin
  if not private.is_treino_admin() then
    raise exception 'not_authorized' using errcode = '42501';
  end if;
  update public.workout_assignments
  set status = 'removed'
  where id = p_assignment_id and status = 'active';
  if not found then raise exception 'active_assignment_not_found'; end if;
end;
$function$;

create or replace function public.admin_save_workout_plan(
  p_plan_id uuid,
  p_title text,
  p_level text,
  p_split_type text,
  p_description text,
  p_is_template boolean,
  p_exercises jsonb
) returns uuid
language plpgsql
security invoker
set search_path = public, auth, pg_temp
as $function$
declare
  v_plan_id uuid := p_plan_id;
begin
  if not private.is_treino_admin() then
    raise exception 'not_authorized' using errcode = '42501';
  end if;
  if p_title is null or char_length(trim(p_title)) not between 2 and 120
     or p_level not in ('Iniciante','Intermediário','Avançado')
     or p_split_type not in ('Corpo inteiro','Superior e inferior','Empurrar, puxar e pernas','Personalizado')
     or jsonb_typeof(p_exercises) <> 'array'
     or jsonb_array_length(p_exercises) < 1
     or jsonb_array_length(p_exercises) > 100 then
    raise exception 'invalid_workout_plan';
  end if;
  if v_plan_id is null then
    insert into public.workout_plans(title,level,split_type,description,duration_weeks,is_template,created_by)
    values(trim(p_title),p_level,p_split_type,coalesce(p_description,''),7,coalesce(p_is_template,false),auth.uid())
    returning id into v_plan_id;
  else
    update public.workout_plans
    set title=trim(p_title),level=p_level,split_type=p_split_type,
        description=coalesce(p_description,''),is_template=coalesce(p_is_template,false)
    where id=v_plan_id;
    if not found then raise exception 'workout_plan_not_found'; end if;
  end if;

  update public.workout_plan_exercises
  set is_active=false
  where plan_id=v_plan_id and is_active;

  insert into public.workout_plan_exercises(
    plan_id,day_label,position,exercise_name,technical_name,muscle_group,sets,reps,
    rest_seconds,tempo,gym_version,home_version,knee_adaptation,back_adaptation,
    observation,photo_url,video_url,is_active
  )
  select v_plan_id,x.day_label,x.position,x.exercise_name,coalesce(x.technical_name,''),
    coalesce(x.muscle_group,'Corpo inteiro'),x.sets,x.reps,x.rest_seconds,
    coalesce(x.tempo,''),coalesce(x.gym_version,''),coalesce(x.home_version,''),
    coalesce(x.knee_adaptation,''),coalesce(x.back_adaptation,''),coalesce(x.observation,''),
    coalesce(x.photo_url,''),coalesce(x.video_url,''),true
  from jsonb_to_recordset(p_exercises) as x(
    day_label text,position smallint,exercise_name text,technical_name text,muscle_group text,
    sets smallint,reps text,rest_seconds smallint,tempo text,gym_version text,home_version text,
    knee_adaptation text,back_adaptation text,observation text,photo_url text,video_url text
  );
  return v_plan_id;
end;
$function$;

revoke all on function public.admin_assign_workout_plan(uuid,uuid[]) from public, anon;
revoke all on function public.admin_remove_workout_assignment(uuid) from public, anon;
revoke all on function public.admin_save_workout_plan(uuid,text,text,text,text,boolean,jsonb) from public, anon;
grant execute on function public.admin_assign_workout_plan(uuid,uuid[]) to authenticated, service_role;
grant execute on function public.admin_remove_workout_assignment(uuid) to authenticated, service_role;
grant execute on function public.admin_save_workout_plan(uuid,text,text,text,text,boolean,jsonb) to authenticated, service_role;

comment on schema private is 'Funções internas de autorização; não expor no esquema REST público.';
comment on function private.is_treino_admin() is
  'Verifica o administrador atual a partir do Auth e do perfil; mantida em esquema interno fora da API pública.';
