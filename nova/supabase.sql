-- =====================================================================
-- Nova TV Premium - control de televisiones
-- Pegar completo en Supabase > SQL Editor > New query > Run
-- =====================================================================

create extension if not exists pgcrypto with schema extensions;

create table if not exists public.nova_devices (
    id              uuid primary key default gen_random_uuid(),
    secret_hash     text not null unique,          -- hash del secreto que guarda la tele
    pair_code       text unique,                   -- codigo de 6 caracteres (null cuando ya esta enlazada)
    owner_id        uuid references auth.users(id) on delete set null,
    name            text not null default 'Television',
    model           text,
    suspended_until timestamptz,                   -- null = servicio activo
    linked_at       timestamptz,
    last_seen       timestamptz not null default now(),
    created_at      timestamptz not null default now()
);

alter table public.nova_devices enable row level security;

-- El dueno (tu cuenta) solo ve y modifica sus propias teles.
drop policy if exists nova_owner_select on public.nova_devices;
create policy nova_owner_select on public.nova_devices
    for select to authenticated using (owner_id = auth.uid());

-- Codigo sin letras confusas (sin 0/O, 1/I/L)
create or replace function public.nova_new_code() returns text
language plpgsql as $$
declare
    alphabet constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    code text;
begin
    loop
        code := '';
        for i in 1..6 loop
            code := code || substr(alphabet, 1 + floor(random() * length(alphabet))::int, 1);
        end loop;
        exit when not exists (select 1 from public.nova_devices where pair_code = code);
    end loop;
    return code;
end $$;

-- ---------------------------------------------------------------------
-- Lo llama la TELEVISION al abrir la app y cada minuto.
-- Registra la tele si es nueva y devuelve su estado.
-- ---------------------------------------------------------------------
create or replace function public.nova_device_hello(p_secret text, p_model text default null)
returns json
language plpgsql security definer set search_path = public, extensions as $$
declare
    h text := encode(extensions.digest(p_secret, 'sha256'), 'hex');
    d public.nova_devices;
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

    return json_build_object(
        'linked',          d.owner_id is not null,
        'pair_code',       d.pair_code,
        'name',            d.name,
        'suspended',       d.suspended_until is not null and d.suspended_until > now(),
        'suspended_until', d.suspended_until,
        'suspended_until_ms', (extract(epoch from d.suspended_until) * 1000)::bigint,
        'server_time_ms',  (extract(epoch from now()) * 1000)::bigint
    );
end $$;

-- ---------------------------------------------------------------------
-- Lo llama el PANEL (tu cuenta) para enlazar una tele con su codigo.
-- ---------------------------------------------------------------------
create or replace function public.nova_claim_device(p_code text, p_name text)
returns json
language plpgsql security definer set search_path = public as $$
declare
    d public.nova_devices;
begin
    if auth.uid() is null then raise exception 'inicia sesion'; end if;

    update public.nova_devices
       set owner_id  = auth.uid(),
           name      = coalesce(nullif(trim(p_name), ''), 'Television'),
           pair_code = null,
           linked_at = now()
     where pair_code = upper(trim(p_code))
       and owner_id is null
    returning * into d;

    if not found then raise exception 'Codigo no encontrado o ya usado'; end if;
    return json_build_object('id', d.id, 'name', d.name);
end $$;

-- ---------------------------------------------------------------------
-- Suspender: p_days = 7 (semana), 30 (mes) o cualquier numero de dias.
-- p_days = 0 reactiva el servicio.
-- ---------------------------------------------------------------------
create or replace function public.nova_set_suspension(p_device uuid, p_days int)
returns json
language plpgsql security definer set search_path = public as $$
declare
    d public.nova_devices;
begin
    if auth.uid() is null then raise exception 'inicia sesion'; end if;

    update public.nova_devices
       set suspended_until = case when p_days <= 0 then null
                                  else now() + make_interval(days => p_days) end
     where id = p_device and owner_id = auth.uid()
    returning * into d;

    if not found then raise exception 'Television no encontrada'; end if;
    return json_build_object('id', d.id, 'suspended_until', d.suspended_until);
end $$;

create or replace function public.nova_rename_device(p_device uuid, p_name text)
returns void
language sql security definer set search_path = public as $$
    update public.nova_devices set name = coalesce(nullif(trim(p_name), ''), name)
     where id = p_device and owner_id = auth.uid();
$$;

-- Desenlazar: la tele vuelve a mostrar un codigo nuevo y no se puede usar.
create or replace function public.nova_unlink_device(p_device uuid)
returns void
language sql security definer set search_path = public as $$
    update public.nova_devices
       set owner_id = null, pair_code = public.nova_new_code(),
           suspended_until = null, linked_at = null
     where id = p_device and owner_id = auth.uid();
$$;

revoke all on function public.nova_new_code() from public, anon, authenticated;
grant execute on function public.nova_device_hello(text, text) to anon, authenticated;
grant execute on function public.nova_claim_device(text, text) to authenticated;
grant execute on function public.nova_set_suspension(uuid, int) to authenticated;
grant execute on function public.nova_rename_device(uuid, text) to authenticated;
grant execute on function public.nova_unlink_device(uuid) to authenticated;

-- Permiso para que tu cuenta pueda leer la lista de teles (la seguridad la pone la politica de arriba)
grant select on public.nova_devices to authenticated;
