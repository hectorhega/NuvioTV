-- =====================================================================
-- Nova TV Premium - SISTEMA DE CREDITOS (hijos, vales y tiempo de servicio)
-- Ejecutar DESPUES de nova-supabase.sql:
-- Supabase > SQL Editor > New query > pegar todo > Run
--
-- Paquetes:  10 creditos = 3 dias | 50 creditos = 15 dias | 100 creditos = 30 dias
-- =====================================================================

-- ---------------------------------------------------------------- hijos
create table if not exists public.nova_kids (
    id            uuid primary key default gen_random_uuid(),
    owner_id      uuid not null default auth.uid() references auth.users(id) on delete cascade,
    name          text not null,
    phone         text,
    access_token  text not null unique default encode(extensions.gen_random_bytes(18), 'hex'),
    service_until timestamptz,                 -- hasta cuando tiene servicio pagado con creditos
    created_at    timestamptz not null default now()
);

alter table public.nova_kids enable row level security;
drop policy if exists nova_kids_owner on public.nova_kids;
create policy nova_kids_owner on public.nova_kids
    for all to authenticated
    using (owner_id = auth.uid()) with check (owner_id = auth.uid());
grant select, insert, update, delete on public.nova_kids to authenticated;

-- cada tele puede pertenecer a un hijo
alter table public.nova_devices add column if not exists kid_id uuid references public.nova_kids(id) on delete set null;

-- --------------------------------------------- vales (comprobantes) y recargas
create table if not exists public.nova_vouchers (
    id          uuid primary key default gen_random_uuid(),
    kid_id      uuid not null references public.nova_kids(id) on delete cascade,
    credits     int  not null check (credits in (10, 50, 100)),
    photo       text,                           -- foto del vale (data URL JPEG, comprimida en el cel)
    status      text not null default 'pendiente' check (status in ('pendiente', 'aprobado', 'rechazado')),
    source      text not null default 'hijo' check (source in ('hijo', 'admin')),
    note        text,
    days_added  int,
    created_at  timestamptz not null default now(),
    reviewed_at timestamptz
);
create index if not exists nova_vouchers_kid on public.nova_vouchers(kid_id, created_at desc);

alter table public.nova_vouchers enable row level security;
drop policy if exists nova_vouchers_owner on public.nova_vouchers;
create policy nova_vouchers_owner on public.nova_vouchers
    for select to authenticated
    using (exists (select 1 from public.nova_kids k where k.id = kid_id and k.owner_id = auth.uid()));
grant select on public.nova_vouchers to authenticated;

create or replace function public.nova_credit_days(p_credits int) returns int
language sql immutable as $$
    select case p_credits when 10 then 3 when 50 then 15 when 100 then 30 end;
$$;

-- suma dias al saldo del hijo (desde ahora si ya se le habia acabado)
create or replace function public.nova_add_days(p_kid uuid, p_days int) returns timestamptz
language sql security definer set search_path = public as $$
    update public.nova_kids
       set service_until = greatest(coalesce(service_until, now()), now()) + make_interval(days => p_days)
     where id = p_kid
    returning service_until;
$$;
revoke all on function public.nova_add_days(uuid, int) from public, anon, authenticated;

-- ---------------------------------------------------------- ADMIN (tu)
create or replace function public.nova_review_voucher(p_voucher uuid, p_approve boolean, p_note text default null)
returns json
language plpgsql security definer set search_path = public as $$
declare
    v public.nova_vouchers;
    days int;
    until timestamptz;
begin
    select v2.* into v from public.nova_vouchers v2
      join public.nova_kids k on k.id = v2.kid_id
     where v2.id = p_voucher and k.owner_id = auth.uid()
     for update of v2;
    if not found then raise exception 'Vale no encontrado'; end if;
    if v.status <> 'pendiente' then raise exception 'Ese vale ya fue revisado'; end if;

    if p_approve then
        days := public.nova_credit_days(v.credits);
        until := public.nova_add_days(v.kid_id, days);
    end if;

    update public.nova_vouchers
       set status = case when p_approve then 'aprobado' else 'rechazado' end,
           note = nullif(trim(p_note), ''), days_added = days, reviewed_at = now()
     where id = v.id;

    return json_build_object('days_added', days, 'service_until', until);
end $$;

-- recarga directa desde el panel (sin vale)
create or replace function public.nova_grant_credits(p_kid uuid, p_credits int, p_note text default null)
returns json
language plpgsql security definer set search_path = public as $$
declare
    days int := public.nova_credit_days(p_credits);
    until timestamptz;
begin
    if days is null then raise exception 'Paquete no valido'; end if;
    if not exists (select 1 from public.nova_kids where id = p_kid and owner_id = auth.uid()) then
        raise exception 'Hijo no encontrado';
    end if;
    until := public.nova_add_days(p_kid, days);
    insert into public.nova_vouchers(kid_id, credits, status, source, note, days_added, reviewed_at)
    values (p_kid, p_credits, 'aprobado', 'admin', nullif(trim(p_note), ''), days, now());
    return json_build_object('days_added', days, 'service_until', until);
end $$;

-- quitar todo el tiempo restante (se suspende ya)
create or replace function public.nova_clear_time(p_kid uuid)
returns void
language sql security definer set search_path = public as $$
    update public.nova_kids set service_until = now() where id = p_kid and owner_id = auth.uid();
$$;

create or replace function public.nova_assign_device(p_device uuid, p_kid uuid)
returns void
language plpgsql security definer set search_path = public as $$
begin
    if p_kid is not null and not exists (select 1 from public.nova_kids where id = p_kid and owner_id = auth.uid()) then
        raise exception 'Hijo no encontrado';
    end if;
    update public.nova_devices set kid_id = p_kid where id = p_device and owner_id = auth.uid();
    if not found then raise exception 'Television no encontrada'; end if;
end $$;

-- ---------------------------------------------------------- APP DEL HIJO
create or replace function public.nova_kid_info(p_token text)
returns json
language plpgsql security definer set search_path = public as $$
declare
    k public.nova_kids;
begin
    select * into k from public.nova_kids where access_token = p_token;
    if not found then raise exception 'Enlace no valido'; end if;

    return json_build_object(
        'name',             k.name,
        'created_at',       k.created_at,
        'service_until',    k.service_until,
        'service_until_ms', (extract(epoch from k.service_until) * 1000)::bigint,
        'server_time_ms',   (extract(epoch from now()) * 1000)::bigint,
        'devices', coalesce((select json_agg(d.name order by d.linked_at) from public.nova_devices d where d.kid_id = k.id), '[]'::json),
        'history', coalesce((
            select json_agg(json_build_object(
                'id', v.id, 'credits', v.credits, 'status', v.status, 'source', v.source,
                'days_added', v.days_added, 'note', v.note,
                'created_at', v.created_at, 'reviewed_at', v.reviewed_at) order by v.created_at desc)
              from (select * from public.nova_vouchers where kid_id = k.id order by created_at desc limit 30) v
        ), '[]'::json)
    );
end $$;

create or replace function public.nova_kid_submit(p_token text, p_credits int, p_photo text)
returns json
language plpgsql security definer set search_path = public as $$
declare
    k public.nova_kids;
    vid uuid;
begin
    select * into k from public.nova_kids where access_token = p_token;
    if not found then raise exception 'Enlace no valido'; end if;
    if public.nova_credit_days(p_credits) is null then raise exception 'Paquete no valido'; end if;
    if p_photo is null or p_photo not like 'data:image/%' then raise exception 'Falta la foto del vale'; end if;
    if length(p_photo) > 2000000 then raise exception 'La foto es demasiado grande'; end if;
    if (select count(*) from public.nova_vouchers where kid_id = k.id and status = 'pendiente') >= 5 then
        raise exception 'Ya tienes 5 vales esperando revision';
    end if;

    insert into public.nova_vouchers(kid_id, credits, photo) values (k.id, p_credits, p_photo)
    returning id into vid;
    return json_build_object('id', vid);
end $$;

-- ------------------------------------- la TELE ahora tambien revisa el saldo
create or replace function public.nova_device_hello(p_secret text, p_model text default null)
returns json
language plpgsql security definer set search_path = public, extensions as $$
declare
    h text := encode(extensions.digest(p_secret, 'sha256'), 'hex');
    d public.nova_devices;
    k public.nova_kids;
    manual boolean;
    no_credit boolean := false;
begin
    if p_secret is null or length(p_secret) < 32 then
        raise exception 'secreto invalido';
    end if;

    select * into d from public.nova_devices where secret_hash = h;

    if not found then
        insert into public.nova_devices(secret_hash, pair_code, model)
        values (h, public.nova_new_code(), left(p_model, 80))
        returning * into d;
    else
        update public.nova_devices
           set last_seen = now(),
               model = coalesce(left(p_model, 80), model),
               pair_code = case when owner_id is null and pair_code is null
                                then public.nova_new_code() else pair_code end
         where id = d.id
        returning * into d;
    end if;

    if d.kid_id is not null then
        select * into k from public.nova_kids where id = d.kid_id;
        no_credit := k.service_until is null or k.service_until <= now();
    end if;
    manual := d.suspended_until is not null and d.suspended_until > now();

    return json_build_object(
        'linked',             d.owner_id is not null,
        'pair_code',          d.pair_code,
        'name',               d.name,
        'kid_name',           k.name,
        'suspended',          manual or no_credit,
        'reason',             case when manual then 'manual' when no_credit then 'creditos' end,
        'suspended_until',    d.suspended_until,
        'suspended_until_ms', (extract(epoch from d.suspended_until) * 1000)::bigint,
        'service_until_ms',   (extract(epoch from k.service_until) * 1000)::bigint,
        'server_time_ms',     (extract(epoch from now()) * 1000)::bigint
    );
end $$;

grant execute on function public.nova_review_voucher(uuid, boolean, text) to authenticated;
grant execute on function public.nova_grant_credits(uuid, int, text) to authenticated;
grant execute on function public.nova_clear_time(uuid) to authenticated;
grant execute on function public.nova_assign_device(uuid, uuid) to authenticated;
grant execute on function public.nova_kid_info(text) to anon, authenticated;
grant execute on function public.nova_kid_submit(text, int, text) to anon, authenticated;
grant execute on function public.nova_credit_days(int) to anon, authenticated;
