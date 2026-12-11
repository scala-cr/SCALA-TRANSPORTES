-- =====================================================================
-- SCALA TRANSPORTES · base de datos (Supabase, plan gratuito)
-- Pegar TODO este archivo en Supabase > SQL Editor > New query > Run.
-- Se puede volver a correr sin perder datos.
-- =====================================================================

-- ---------- 1. Perfiles: una fila por persona que se registra ----------
create table if not exists public.perfiles (
  id        uuid primary key references auth.users(id) on delete cascade,
  email     text,
  nombre    text,
  rol       text not null default 'pendiente'
            check (rol in ('pendiente','solicitante','camion','buseta','admin')),
  creado    timestamptz not null default now()
);

-- Correo del administrador principal
create or replace function public.correo_admin() returns text
language sql immutable as $$ select 'daniel.moreno@scala.cr'::text $$;

-- Al registrarse alguien, se crea su perfil (pendiente, salvo el admin)
create or replace function public.nuevo_usuario() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.perfiles (id, email, nombre, rol)
  values (
    new.id,
    lower(new.email),
    coalesce(nullif(new.raw_user_meta_data->>'nombre',''), split_part(new.email,'@',1)),
    case when lower(new.email) = public.correo_admin() then 'admin' else 'pendiente' end
  )
  on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists al_registrarse on auth.users;
create trigger al_registrarse after insert on auth.users
  for each row execute function public.nuevo_usuario();

-- Si el administrador ya se había registrado antes de correr esto
insert into public.perfiles (id, email, nombre, rol)
select id, lower(email), coalesce(raw_user_meta_data->>'nombre', split_part(email,'@',1)), 'admin'
from auth.users where lower(email) = public.correo_admin()
on conflict (id) do update set rol = 'admin';

-- Funciones de ayuda para las reglas
create or replace function public.mi_rol() returns text
language sql stable security definer set search_path = public as $$
  select rol from public.perfiles where id = auth.uid()
$$;
create or replace function public.es_admin() returns boolean
language sql stable as $$ select coalesce(public.mi_rol() = 'admin', false) $$;
create or replace function public.aprobado() returns boolean
language sql stable as $$ select coalesce(public.mi_rol() <> 'pendiente', false) $$;

-- Nadie puede cambiarse su propio rol, salvo un administrador
create or replace function public.proteger_rol() returns trigger
language plpgsql as $$
begin
  if new.rol is distinct from old.rol and not public.es_admin() then
    raise exception 'Solo un administrador puede cambiar funciones';
  end if;
  if old.email = public.correo_admin() then new.rol := 'admin'; end if; -- el admin principal no se puede quitar
  return new;
end $$;
drop trigger if exists rol_protegido on public.perfiles;
create trigger rol_protegido before update on public.perfiles
  for each row execute function public.proteger_rol();

-- ---------- 2. Proyectos ----------
create table if not exists public.proyectos (
  id      bigint generated always as identity primary key,
  nombre  text not null unique,
  creado  timestamptz not null default now()
);

-- ---------- 3. Pedidos de transporte ----------
create table if not exists public.pedidos (
  id           uuid primary key default gen_random_uuid(),
  proyecto     text not null,
  solicitante  text,
  contacto     text,
  origen       text not null,
  destino      text not null,
  fecha        date not null,
  hora         text not null,
  duracion     numeric not null default 2,
  vehiculo     text not null default '' check (vehiculo in ('','camion','buseta')),
  urgencia     text not null default 'normal' check (urgencia in ('baja','normal','alta','urgente')),
  estado       text not null default 'pendiente'
               check (estado in ('pendiente','asignado','en_ruta','recogido','entregado','cancelado')),
  carga        text,
  notas        text,
  adjuntos     jsonb not null default '[]'::jsonb,
  historial    jsonb not null default '{}'::jsonb,
  creado_por   uuid references auth.users(id) on delete set null default auth.uid(),
  creado       timestamptz not null default now(),
  modificado   timestamptz not null default now()
);
create index if not exists pedidos_fecha on public.pedidos (fecha);

-- ---------- 4. Estado de cada vehículo ----------
create table if not exists public.flota (
  vehiculo       text primary key check (vehiculo in ('camion','buseta')),
  estado         text,
  ubicacion      text,
  pedido_actual  uuid,
  actualizado    timestamptz not null default now()
);
insert into public.flota (vehiculo) values ('camion'),('buseta') on conflict do nothing;

-- ---------- 5. Reglas de acceso (RLS) ----------
alter table public.perfiles  enable row level security;
alter table public.proyectos enable row level security;
alter table public.pedidos   enable row level security;
alter table public.flota     enable row level security;

drop policy if exists "ver perfiles" on public.perfiles;
create policy "ver perfiles" on public.perfiles for select to authenticated
  using (id = auth.uid() or public.aprobado());
drop policy if exists "editar perfil" on public.perfiles;
create policy "editar perfil" on public.perfiles for update to authenticated
  using (id = auth.uid() or public.es_admin()) with check (id = auth.uid() or public.es_admin());

drop policy if exists "proyectos" on public.proyectos;
create policy "proyectos" on public.proyectos for all to authenticated
  using (public.aprobado()) with check (public.aprobado());

drop policy if exists "ver pedidos" on public.pedidos;
create policy "ver pedidos" on public.pedidos for select to authenticated using (public.aprobado());
drop policy if exists "crear pedidos" on public.pedidos;
create policy "crear pedidos" on public.pedidos for insert to authenticated with check (public.aprobado());
drop policy if exists "editar pedidos" on public.pedidos;
create policy "editar pedidos" on public.pedidos for update to authenticated
  using (public.aprobado()) with check (public.aprobado());
drop policy if exists "borrar pedidos" on public.pedidos;
create policy "borrar pedidos" on public.pedidos for delete to authenticated
  using (creado_por = auth.uid() or public.es_admin());

drop policy if exists "flota" on public.flota;
create policy "flota" on public.flota for all to authenticated
  using (public.aprobado()) with check (public.aprobado());

-- ---------- 6. Tiempo real (los cambios llegan solos a todos) ----------
do $$ begin
  begin alter publication supabase_realtime add table public.pedidos;   exception when others then null; end;
  begin alter publication supabase_realtime add table public.flota;     exception when others then null; end;
  begin alter publication supabase_realtime add table public.proyectos; exception when others then null; end;
  begin alter publication supabase_realtime add table public.perfiles;  exception when others then null; end;
end $$;

-- ---------- 7. Fotos y documentos adjuntos ----------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('adjuntos','adjuntos', true, 33554432,
        array['image/jpeg','image/png','image/webp','image/gif','image/heic','application/pdf','text/plain','text/csv'])
on conflict (id) do update set public = true, file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "subir adjuntos" on storage.objects;
create policy "subir adjuntos" on storage.objects for insert to authenticated
  with check (bucket_id = 'adjuntos' and public.aprobado());
drop policy if exists "borrar adjuntos" on storage.objects;
create policy "borrar adjuntos" on storage.objects for delete to authenticated
  using (bucket_id = 'adjuntos' and (owner = auth.uid() or public.es_admin()));
