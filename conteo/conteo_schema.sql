-- FARDA · App de conteo (conteo/) — tablas nuevas. No toca las tablas existentes.
create table if not exists conteo_conteos (
  id bigint generated always as identity primary key,
  fecha date not null default current_date,
  nombre text not null,
  estado text not null default 'abierto' check (estado in ('abierto','cerrado')),
  creado timestamptz not null default now(),
  cerrado_en timestamptz
);
create unique index if not exists conteo_un_solo_abierto on conteo_conteos ((estado)) where estado = 'abierto';

create table if not exists conteo_cargas (
  id text primary key,                    -- lo genera el teléfono (sirve para subir sin señal sin duplicar)
  conteo_id bigint not null references conteo_conteos(id),
  sector text not null,
  grupo text,
  producto text not null,
  unidad text,
  lugar text not null default '',
  expresion text,
  cantidad numeric,
  persona text not null,
  es_nuevo boolean not null default false,
  anulado boolean not null default false,
  editado_por text,
  creado timestamptz not null default now(),
  actualizado timestamptz not null default now()
);
create index if not exists conteo_cargas_conteo on conteo_cargas (conteo_id);

create table if not exists conteo_sectores (
  conteo_id bigint not null references conteo_conteos(id),
  sector text not null,
  persona text,
  estado text not null default 'en curso' check (estado in ('en curso','terminado')),
  actualizado timestamptz not null default now(),
  primary key (conteo_id, sector)
);

create table if not exists conteo_sinonimos (
  alias text not null,
  producto text not null,
  primary key (alias, producto)
);

alter table conteo_conteos enable row level security;
alter table conteo_cargas enable row level security;
alter table conteo_sectores enable row level security;
alter table conteo_sinonimos enable row level security;

-- los que cuentan entran sin usuario (anon): leen el conteo y cargan.
create policy conteo_conteos_leer on conteo_conteos for select to anon, authenticated using (true);
create policy conteo_conteos_admin on conteo_conteos for all to authenticated using ((auth.jwt() ->> 'email') = 'comprasfardafuego@gmail.com') with check ((auth.jwt() ->> 'email') = 'comprasfardafuego@gmail.com');
create policy conteo_cargas_leer on conteo_cargas for select to anon, authenticated using (true);
create policy conteo_cargas_cargar on conteo_cargas for insert to anon, authenticated
  with check (exists (select 1 from conteo_conteos c where c.id = conteo_id and c.estado = 'abierto'));
create policy conteo_cargas_editar on conteo_cargas for update to anon, authenticated
  using (exists (select 1 from conteo_conteos c where c.id = conteo_id and c.estado = 'abierto'))
  with check (exists (select 1 from conteo_conteos c where c.id = conteo_id and c.estado = 'abierto'));
create policy conteo_sectores_leer on conteo_sectores for select to anon, authenticated using (true);
create policy conteo_sectores_cargar on conteo_sectores for insert to anon, authenticated
  with check (exists (select 1 from conteo_conteos c where c.id = conteo_id and c.estado = 'abierto'));
create policy conteo_sectores_editar on conteo_sectores for update to anon, authenticated
  using (exists (select 1 from conteo_conteos c where c.id = conteo_id and c.estado = 'abierto'));
create policy conteo_sinonimos_leer on conteo_sinonimos for select to anon, authenticated using (true);
create policy conteo_sinonimos_admin on conteo_sinonimos for all to authenticated using ((auth.jwt() ->> 'email') = 'comprasfardafuego@gmail.com') with check ((auth.jwt() ->> 'email') = 'comprasfardafuego@gmail.com');

-- sinónimos propios de FARDA (nombres de la planilla del 14/12)
insert into conteo_sinonimos (alias, producto) values
 ('cebollon','Cebolla'),('pomodoro','Puré de tomate (Mutti)'),('mutti','Puré de tomate (Mutti)'),('lee kum kee','Salsa de soja'),('soja','Salsa de soja'),
 ('pestaña','Ceja / pestaña de ojo de bife'),('chipiron','Chipirones (calamaretti)'),('carne picada','Picada de roast beef (carne picada)'),('quijada','Carrillera (quijada)')
on conflict do nothing;
