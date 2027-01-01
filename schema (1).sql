-- ============================================================
-- HENZO FREITAS — Portfólio
-- Rode este arquivo no SQL Editor do Supabase (uma vez).
-- Troque SEU@EMAIL pelo e-mail do administrador antes de rodar.
-- ============================================================

create extension if not exists "uuid-ossp";

-- ---------- TABELAS ----------
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  role text not null default 'admin' check (role in ('admin')),
  created_at timestamptz default now()
);

create table if not exists public.categories (
  id uuid primary key default uuid_generate_v4(),
  name text not null,
  slug text not null unique,
  created_at timestamptz default now()
);

create table if not exists public.projects (
  id uuid primary key default uuid_generate_v4(),
  title text not null,
  slug text not null unique,
  category text not null,
  year text,
  short_description text,
  description text,
  objective text,
  concept text,
  cover_url text,
  images jsonb not null default '[]'::jsonb,     -- [{url, caption}]
  drawings jsonb not null default '[]'::jsonb,   -- [{url, caption}]
  renders jsonb not null default '[]'::jsonb,    -- [{url, caption}]
  pdf_url text,
  video_url text,
  featured boolean not null default false,
  published boolean not null default true,
  sort_order int not null default 0,
  created_at timestamptz default now()
);

create table if not exists public.project_videos (
  id uuid primary key default uuid_generate_v4(),
  project_id uuid references public.projects(id) on delete cascade,
  title text not null,
  description text,
  video_url text not null,
  poster_url text,
  created_at timestamptz default now()
);

create table if not exists public.experiences (
  id uuid primary key default uuid_generate_v4(),
  role text not null,
  company text,
  period text,
  description text,
  learnings jsonb not null default '[]'::jsonb,
  image_url text,
  sort_order int not null default 0,
  created_at timestamptz default now()
);

create table if not exists public.site_settings (
  key text primary key,
  value text
);

create table if not exists public.messages (
  id uuid primary key default uuid_generate_v4(),
  name text not null,
  email text not null,
  message text not null,
  created_at timestamptz default now()
);

-- ---------- RLS ----------
alter table public.profiles enable row level security;
alter table public.categories enable row level security;
alter table public.projects enable row level security;
alter table public.project_videos enable row level security;
alter table public.experiences enable row level security;
alter table public.site_settings enable row level security;
alter table public.messages enable row level security;

-- ---------- POLÍTICAS ----------
-- leitura pública do conteúdo publicado
drop policy if exists "public read projects" on public.projects;
create policy "public read projects" on public.projects
  for select using (published = true);

drop policy if exists "public read categories" on public.categories;
create policy "public read categories" on public.categories for select using (true);

drop policy if exists "public read videos" on public.project_videos;
create policy "public read videos" on public.project_videos for select using (true);

drop policy if exists "public read experiences" on public.experiences;
create policy "public read experiences" on public.experiences for select using (true);

drop policy if exists "public read settings" on public.site_settings;
create policy "public read settings" on public.site_settings for select using (true);

-- escrita apenas para admin (perfil cadastrado)
create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid());
$$;

drop policy if exists "admin write projects" on public.projects;
create policy "admin write projects" on public.projects
  for all using (public.is_admin()) with check (public.is_admin());

drop policy if exists "admin write categories" on public.categories;
create policy "admin write categories" on public.categories
  for all using (public.is_admin()) with check (public.is_admin());

drop policy if exists "admin write videos" on public.project_videos;
create policy "admin write videos" on public.project_videos
  for all using (public.is_admin()) with check (public.is_admin());

drop policy if exists "admin write experiences" on public.experiences;
create policy "admin write experiences" on public.experiences
  for all using (public.is_admin()) with check (public.is_admin());

drop policy if exists "admin write settings" on public.site_settings;
create policy "admin write settings" on public.site_settings
  for all using (public.is_admin()) with check (public.is_admin());

-- mensagens: qualquer visitante pode enviar, só admin lê
drop policy if exists "public insert messages" on public.messages;
create policy "public insert messages" on public.messages
  for insert with check (true);
drop policy if exists "admin read messages" on public.messages;
create policy "admin read messages" on public.messages
  for select using (public.is_admin());

-- ---------- STORAGE ----------
insert into storage.buckets (id, name, public) values ('media', 'media', true)
on conflict (id) do nothing;

drop policy if exists "public read media" on storage.objects;
create policy "public read media" on storage.objects
  for select using (bucket_id = 'media');

drop policy if exists "admin upload media" on storage.objects;
create policy "admin upload media" on storage.objects
  for insert with check (bucket_id = 'media' and public.is_admin());

drop policy if exists "admin update media" on storage.objects;
create policy "admin update media" on storage.objects
  for update using (bucket_id = 'media' and public.is_admin());

drop policy if exists "admin delete media" on storage.objects;
create policy "admin delete media" on storage.objects
  for delete using (bucket_id = 'media' and public.is_admin());

-- ---------- SEED ----------
insert into public.categories (name, slug) values
 ('Projetos residenciais','residencial'),
 ('Projetos comerciais','comercial'),
 ('Interiores','interiores'),
 ('Kitnets e habitação compacta','compacta'),
 ('Projetos com containers','container'),
 ('Desenho técnico','tecnico'),
 ('Modelagem 3D','3d'),
 ('Estudos arquitetônicos','estudos')
on conflict (slug) do nothing;

insert into public.site_settings (key,value) values
 ('email','henzof418@gmail.com'),
 ('whatsapp','5588981957544'),
 ('instagram','#'),
 ('linkedin','#')
on conflict (key) do nothing;

insert into public.projects (title, slug, category, year, short_description, description, objective, concept, cover_url, featured, published)
values
 ('Casa Horizonte','casa-horizonte','residencial','2025',
  'Residência de dois pavimentos com volumes em concreto aparente e piscina integrada.',
  'Residência unifamiliar de dois pavimentos, com volumetria escalonada, grandes planos de vidro e integração total entre interior e deck.',
  'Criar uma casa solar e integrada ao terreno, com privacidade nos quartos e convivência ampla no térreo.',
  'Volumes puros em concreto aparente apoiados sobre base transparente, com um eixo de circulação que organiza o programa.',
  'https://images.unsplash.com/photo-1600585154340-be6161a56a0c?auto=format&fit=crop&w=1400&q=80', true, true),
 ('Galeria Café 92','galeria-cafe-92','comercial','2025',
  'Projeto comercial com mezanino e fachada em brise metálico.',
  'Espaço comercial para cafeteria e exposição, com mezanino, cozinha aberta e fachada permeável.',
  'Atrair fluxo de pedestres e permitir usos simultâneos de café e exposição.',
  'Fachada em brise metálico que filtra o sol poente e cria ritmo visual para a rua.',
  'https://images.unsplash.com/photo-1600607687939-ce8a6c25118c?auto=format&fit=crop&w=1400&q=80', true, true),
 ('Apartamento Luz','apartamento-luz','interiores','2024',
  'Interiores minimalistas com marcenaria sob medida e luz indireta.',
  'Reforma de apartamento com reorganização dos ambientes, marcenaria integrada e iluminação em linha contínua.',
  'Ampliar a sensação de espaço e melhorar o fluxo entre sala, cozinha e varanda.',
  'Paleta neutra, poucos materiais e luz artificial indireta como elemento principal.',
  'https://images.unsplash.com/photo-1616486338812-3dadae4b4ace?auto=format&fit=crop&w=1400&q=80', true, true),
 ('Kitnet Compacta 18m²','kitnet-compacta','compacta','2024',
  'Habitação compacta com mobiliário multifuncional.',
  'Projeto de habitação compacta com cozinha linear, banheiro integrado e mobiliário que se transforma.',
  'Oferecer funcionalidade completa em 18 m² sem perder conforto.',
  'Módulos repetidos e otimização de cada centímetro, com pé-direito valorizado.',
  'https://images.unsplash.com/photo-1502672260266-1c1ef2d93688?auto=format&fit=crop&w=1400&q=80', false, true),
 ('Casa Container','casa-container','container','2024',
  'Residência em containers reutilizados com cobertura verde.',
  'Projeto residencial a partir de dois containers reutilizados, com isolamento térmico e deck de madeira.',
  'Demonstrar uma alternativa sustentável e rápida de construir.',
  'Aço exposto, madeira e vegetação como contraponto ao material industrial.',
  'https://images.unsplash.com/photo-1523217582562-09d0def993a6?auto=format&fit=crop&w=1400&q=80', false, true),
 ('Planta Residencial A2','planta-residencial-a2','tecnico','2025',
  'Planta baixa, cortes e fachadas de residência unifamiliar.',
  'Prancha técnica completa em AutoCAD com planta baixa, cortes, fachadas e detalhamentos.',
  'Aplicar normalização e cotagem em um projeto completo.',
  'Organização da prancha por hierarquia de informação e escalas.',
  'https://images.unsplash.com/photo-1503387762-592deb58ef4e?auto=format&fit=crop&w=1400&q=80', false, true),
 ('Estudo de Massa 3D','estudo-de-massa-3d','3d','2025',
  'Modelagem tridimensional com estudo de volumetria e insolação.',
  'Modelo no SketchUp para estudo de volumes, implantação e sombras.',
  'Testar proporções e a relação com o entorno antes do projeto detalhado.',
  'A massa como instrumento de decisão, não como representação final.',
  'https://images.unsplash.com/photo-1503389152951-9f343605f61e?auto=format&fit=crop&w=1400&q=80', false, true),
 ('Praça Urbana','praca-urbana','estudos','2023',
  'Estudo de regeneração urbana com áreas de permanência.',
  'Estudo arquitetônico de uma praça com acessibilidade, vegetação nativa e áreas de convívio.',
  'Propor um espaço público que seja acolhedor para todas as idades.',
  'Permanência em vez de passagem: bancos, sombra e percursos contínuos.',
  'https://images.unsplash.com/photo-1518005020951-eccb494ad742?auto=format&fit=crop&w=1400&q=80', false, true)
on conflict (slug) do nothing;
