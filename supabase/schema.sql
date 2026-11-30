-- ==========================================================
-- Yanbal Pedidos - Esquema, seguridad (RLS) y funciones
-- ==========================================================

-- ---------- FUNCIONES AUXILIARES ----------
create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;

-- ---------- TABLAS ----------
create table public.perfiles (
  id uuid primary key references auth.users(id) on delete cascade,
  nombre_completo text not null,
  correo text,
  telefono text,
  rol text not null default 'consultora'
    check (rol in ('consultora','administrador')),
  activo boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.campanas (
  id uuid primary key default gen_random_uuid(),
  nombre text not null,
  fecha_inicio date not null,
  fecha_cierre date not null,
  vigente boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (fecha_cierre >= fecha_inicio)
);
-- Solo una campaña vigente a la vez
create unique index uq_campana_vigente on public.campanas (vigente) where vigente;

create table public.productos (
  id uuid primary key default gen_random_uuid(),
  campana_id uuid not null references public.campanas(id) on delete cascade,
  codigo text not null,
  nombre text not null,
  descripcion text,
  categoria text not null,
  precio numeric(10,2) not null check (precio >= 0),
  en_promocion boolean not null default false,
  precio_promocion numeric(10,2) check (precio_promocion >= 0),
  stock integer check (stock >= 0),          -- null = sin control de stock
  disponible boolean not null default true,  -- false = agotado
  imagen_path text,                          -- ruta dentro del bucket 'productos'
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (campana_id, codigo),
  check (not en_promocion or precio_promocion is not null)
);

create table public.clientes (
  id uuid primary key default gen_random_uuid(),
  consultora_id uuid not null references public.perfiles(id) on delete cascade,
  nombre_completo text not null,
  telefono text not null,
  direccion text,
  notas text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Pedido general enviado a la empresa (consolidado por campaña)
create table public.pedidos (
  id uuid primary key default gen_random_uuid(),
  consultora_id uuid not null references public.perfiles(id),
  campana_id uuid not null references public.campanas(id),
  estado text not null default 'Recibido'
    check (estado in ('Recibido','Verificado','En Preparación','Despachado')),
  total numeric(12,2) not null default 0,
  enviado_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.detalle_pedido (
  id uuid primary key default gen_random_uuid(),
  pedido_id uuid not null references public.pedidos(id) on delete cascade,
  producto_id uuid not null references public.productos(id),
  cantidad integer not null check (cantidad > 0),
  precio_unitario numeric(10,2) not null check (precio_unitario >= 0),
  subtotal numeric(12,2) generated always as (cantidad * precio_unitario) stored,
  unique (pedido_id, producto_id)
);

-- Pedido individual por cliente (borrador hasta consolidar)
create table public.pedidos_cliente (
  id uuid primary key default gen_random_uuid(),
  consultora_id uuid not null references public.perfiles(id),
  cliente_id uuid not null references public.clientes(id),
  campana_id uuid not null references public.campanas(id),
  estado text not null default 'borrador' check (estado in ('borrador','consolidado')),
  pedido_id uuid references public.pedidos(id),  -- pedido general al consolidar
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
-- Un solo borrador por cliente y campaña
create unique index uq_borrador_cliente_campana
  on public.pedidos_cliente (cliente_id, campana_id) where estado = 'borrador';

create table public.detalle_pedido_cliente (
  id uuid primary key default gen_random_uuid(),
  pedido_cliente_id uuid not null references public.pedidos_cliente(id) on delete cascade,
  producto_id uuid not null references public.productos(id),
  cantidad integer not null check (cantidad > 0),
  precio_unitario numeric(10,2) not null default 0,  -- lo fija el servidor
  subtotal numeric(12,2) generated always as (cantidad * precio_unitario) stored,
  unique (pedido_cliente_id, producto_id)
);

create index on public.productos (campana_id, categoria);
create index on public.clientes (consultora_id);
create index on public.pedidos (consultora_id, estado);
create index on public.pedidos_cliente (consultora_id, campana_id);

-- ---------- TRIGGERS updated_at ----------
create trigger t_upd_perfiles before update on public.perfiles
  for each row execute function public.set_updated_at();
create trigger t_upd_campanas before update on public.campanas
  for each row execute function public.set_updated_at();
create trigger t_upd_productos before update on public.productos
  for each row execute function public.set_updated_at();
create trigger t_upd_clientes before update on public.clientes
  for each row execute function public.set_updated_at();
create trigger t_upd_pedidos before update on public.pedidos
  for each row execute function public.set_updated_at();
create trigger t_upd_pedidos_cliente before update on public.pedidos_cliente
  for each row execute function public.set_updated_at();

-- ---------- ROLES Y PERFIL AUTOMÁTICO ----------
create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.perfiles
    where id = auth.uid() and rol = 'administrador' and activo
  );
$$;

-- Todo usuario nuevo nace como 'consultora'. Los administradores se asignan por SQL.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.perfiles (id, nombre_completo, correo)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'nombre_completo', split_part(new.email,'@',1)),
    new.email
  );
  return new;
end $$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Impide que un usuario cambie su propio rol o estado (auth.uid() es null en el SQL Editor)
create or replace function public.proteger_perfil()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null and (
       new.rol is distinct from old.rol
    or new.activo is distinct from old.activo
    or new.id is distinct from old.id) then
    raise exception 'No está permitido modificar el rol, el estado ni el id del perfil';
  end if;
  return new;
end $$;

create trigger t_proteger_perfil before update on public.perfiles
  for each row execute function public.proteger_perfil();

-- ---------- PRECIOS Y STOCK CONTROLADOS POR EL SERVIDOR ----------
create or replace function public.precio_vigente(
  p_en_promocion boolean, p_precio_promocion numeric, p_precio numeric)
returns numeric language sql immutable as $$
  select case when p_en_promocion and p_precio_promocion is not null
              then p_precio_promocion else p_precio end;
$$;

create or replace function public.fijar_precio_detalle()
returns trigger language plpgsql as $$
declare
  v_prod public.productos%rowtype;
  v_campana uuid;
begin
  select * into v_prod from public.productos where id = new.producto_id;
  if not found then raise exception 'El producto no existe'; end if;

  select campana_id into v_campana from public.pedidos_cliente where id = new.pedido_cliente_id;
  if v_prod.campana_id is distinct from v_campana then
    raise exception 'El producto no pertenece a la campaña del pedido';
  end if;
  if not v_prod.disponible then
    raise exception 'El producto % está agotado', v_prod.codigo;
  end if;
  if v_prod.stock is not null and new.cantidad > v_prod.stock then
    raise exception 'Stock insuficiente para % (disponible: %)', v_prod.codigo, v_prod.stock;
  end if;

  new.precio_unitario := public.precio_vigente(
    v_prod.en_promocion, v_prod.precio_promocion, v_prod.precio);
  return new;
end $$;

create trigger t_fijar_precio_detalle
  before insert or update of cantidad, producto_id on public.detalle_pedido_cliente
  for each row execute function public.fijar_precio_detalle();

-- ---------- ENVÍO ATÓMICO DEL PEDIDO GENERAL ----------
create or replace function public.enviar_pedido(p_campana_id uuid)
returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_uid uuid := auth.uid();
  v_pedido_id uuid;
begin
  if v_uid is null then raise exception 'No autenticado'; end if;
  if not exists (select 1 from perfiles where id = v_uid and rol = 'consultora' and activo) then
    raise exception 'Solo las consultoras pueden enviar pedidos';
  end if;
  if not exists (select 1 from campanas where id = p_campana_id and vigente) then
    raise exception 'La campaña no está vigente';
  end if;

  -- Bloquea los borradores: evita envíos duplicados por pulsaciones simultáneas
  perform 1 from pedidos_cliente
   where consultora_id = v_uid and campana_id = p_campana_id and estado = 'borrador'
   for update;

  if not exists (
    select 1 from detalle_pedido_cliente d
    join pedidos_cliente pc on pc.id = d.pedido_cliente_id
    where pc.consultora_id = v_uid and pc.campana_id = p_campana_id and pc.estado = 'borrador'
  ) then
    raise exception 'No hay productos para enviar';
  end if;

  if exists (
    select 1 from detalle_pedido_cliente d
    join pedidos_cliente pc on pc.id = d.pedido_cliente_id
    join productos p on p.id = d.producto_id
    where pc.consultora_id = v_uid and pc.campana_id = p_campana_id and pc.estado = 'borrador'
      and (not p.disponible or (p.stock is not null and d.cantidad > p.stock))
  ) then
    raise exception 'Hay productos agotados o sin stock suficiente en los pedidos';
  end if;

  insert into pedidos (consultora_id, campana_id)
  values (v_uid, p_campana_id) returning id into v_pedido_id;

  insert into detalle_pedido (pedido_id, producto_id, cantidad, precio_unitario)
  select v_pedido_id, d.producto_id, sum(d.cantidad),
         public.precio_vigente(p.en_promocion, p.precio_promocion, p.precio)
  from detalle_pedido_cliente d
  join pedidos_cliente pc on pc.id = d.pedido_cliente_id
  join productos p on p.id = d.producto_id
  where pc.consultora_id = v_uid and pc.campana_id = p_campana_id and pc.estado = 'borrador'
  group by d.producto_id, p.en_promocion, p.precio_promocion, p.precio;

  update pedidos
     set total = (select coalesce(sum(subtotal),0) from detalle_pedido where pedido_id = v_pedido_id)
   where id = v_pedido_id;

  update pedidos_cliente
     set estado = 'consolidado', pedido_id = v_pedido_id
   where consultora_id = v_uid and campana_id = p_campana_id and estado = 'borrador';

  return v_pedido_id;
end $$;

revoke execute on function public.enviar_pedido(uuid) from public, anon;
grant execute on function public.enviar_pedido(uuid) to authenticated;

-- ---------- ROW LEVEL SECURITY ----------
alter table public.perfiles               enable row level security;
alter table public.campanas               enable row level security;
alter table public.productos              enable row level security;
alter table public.clientes               enable row level security;
alter table public.pedidos                enable row level security;
alter table public.detalle_pedido         enable row level security;
alter table public.pedidos_cliente        enable row level security;
alter table public.detalle_pedido_cliente enable row level security;

-- perfiles
create policy perfiles_select on public.perfiles for select to authenticated
  using (id = auth.uid() or public.is_admin());
create policy perfiles_update_propio on public.perfiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

-- campañas y productos: lectura para usuarios autenticados, escritura solo admin
create policy campanas_select on public.campanas for select to authenticated using (true);
create policy campanas_admin on public.campanas for all to authenticated
  using (public.is_admin()) with check (public.is_admin());
create policy productos_select on public.productos for select to authenticated using (true);
create policy productos_admin on public.productos for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- clientes: solo los de la consultora
create policy clientes_propios on public.clientes for all to authenticated
  using (consultora_id = auth.uid()) with check (consultora_id = auth.uid());

-- pedidos generales: la consultora solo lee los suyos (se crean únicamente con enviar_pedido);
-- el administrador lee todos y puede cambiar el estado
create policy pedidos_select on public.pedidos for select to authenticated
  using (consultora_id = auth.uid() or public.is_admin());
create policy pedidos_update_admin on public.pedidos for update to authenticated
  using (public.is_admin()) with check (public.is_admin());

create policy detalle_pedido_select on public.detalle_pedido for select to authenticated
  using (exists (select 1 from public.pedidos p
                 where p.id = pedido_id
                   and (p.consultora_id = auth.uid() or public.is_admin())));

-- pedidos por cliente (borradores)
create policy pc_select on public.pedidos_cliente for select to authenticated
  using (consultora_id = auth.uid());
create policy pc_insert on public.pedidos_cliente for insert to authenticated
  with check (consultora_id = auth.uid()
              and estado = 'borrador'
              and exists (select 1 from public.clientes c
                          where c.id = cliente_id and c.consultora_id = auth.uid()));
create policy pc_delete on public.pedidos_cliente for delete to authenticated
  using (consultora_id = auth.uid() and estado = 'borrador');

create policy dpc_select on public.detalle_pedido_cliente for select to authenticated
  using (exists (select 1 from public.pedidos_cliente pc
                 where pc.id = pedido_cliente_id and pc.consultora_id = auth.uid()));
create policy dpc_insert on public.detalle_pedido_cliente for insert to authenticated
  with check (exists (select 1 from public.pedidos_cliente pc
                      where pc.id = pedido_cliente_id
                        and pc.consultora_id = auth.uid() and pc.estado = 'borrador'));
create policy dpc_update on public.detalle_pedido_cliente for update to authenticated
  using (exists (select 1 from public.pedidos_cliente pc
                 where pc.id = pedido_cliente_id
                   and pc.consultora_id = auth.uid() and pc.estado = 'borrador'))
  with check (exists (select 1 from public.pedidos_cliente pc
                      where pc.id = pedido_cliente_id
                        and pc.consultora_id = auth.uid() and pc.estado = 'borrador'));
create policy dpc_delete on public.detalle_pedido_cliente for delete to authenticated
  using (exists (select 1 from public.pedidos_cliente pc
                 where pc.id = pedido_cliente_id
                   and pc.consultora_id = auth.uid() and pc.estado = 'borrador'));

-- ---------- STORAGE (imágenes del catálogo) ----------
insert into storage.buckets (id, name, public)
values ('productos', 'productos', true)
on conflict (id) do nothing;

create policy productos_img_admin_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'productos' and public.is_admin());
create policy productos_img_admin_update on storage.objects for update to authenticated
  using (bucket_id = 'productos' and public.is_admin());
create policy productos_img_admin_delete on storage.objects for delete to authenticated
  using (bucket_id = 'productos' and public.is_admin());

-- ---------- REALTIME ----------
alter publication supabase_realtime add table public.pedidos;