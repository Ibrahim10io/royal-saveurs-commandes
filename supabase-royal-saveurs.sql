-- Royal Saveurs Labège — schéma Supabase complet
-- 1) Remplacer l'email ci-dessous par l'email réel du gérant / de l'équipe.
-- 2) Exécuter tout ce fichier dans Supabase > SQL Editor.
-- 3) Fermer les inscriptions publiques dans Authentication > Providers > Email.
-- Ne jamais utiliser ni partager la clé service_role dans le site ou le chat.

create table if not exists public.staff_emails (
  email text primary key
);
insert into public.staff_emails(email)
values ('REMPLACER_PAR_EMAIL_GERANT@exemple.fr')
on conflict (email) do nothing;

create or replace function public.is_staff()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.staff_emails
    where lower(email) = lower(coalesce(auth.jwt()->>'email',''))
  );
$$;
revoke all on function public.is_staff() from public;
grant execute on function public.is_staff() to authenticated;

create table if not exists public.produits (
  id bigint generated always as identity primary key,
  nom text not null,
  categorie text not null default 'Spécialités',
  prix numeric(8,2) check (prix is null or prix >= 0),
  description text not null default '',
  disponible boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.commandes (
  id bigint generated always as identity primary key,
  numero text unique,
  client_nom text not null check (char_length(trim(client_nom)) between 1 and 120),
  client_tel text not null check (char_length(trim(client_tel)) between 6 and 30),
  retrait text not null default '',
  statut text not null default 'pending'
    check (statut in ('pending','accepted','preparing','ready','done','refused')),
  note text not null default '',
  code_suivi text,
  articles jsonb not null default '[]'::jsonb check (jsonb_typeof(articles)='array'),
  total numeric(10,2) check (total is null or total >= 0),
  created_at timestamptz not null default now()
);

alter table public.staff_emails enable row level security;
alter table public.produits enable row level security;
alter table public.commandes enable row level security;

drop policy if exists "staff read produits" on public.produits;
drop policy if exists "staff insert produits" on public.produits;
drop policy if exists "staff update produits" on public.produits;
drop policy if exists "staff delete produits" on public.produits;
create policy "staff read produits" on public.produits for select to authenticated using (public.is_staff());
create policy "staff insert produits" on public.produits for insert to authenticated with check (public.is_staff());
create policy "staff update produits" on public.produits for update to authenticated using (public.is_staff()) with check (public.is_staff());
create policy "staff delete produits" on public.produits for delete to authenticated using (public.is_staff());

drop policy if exists "staff read commandes" on public.commandes;
drop policy if exists "staff update commandes" on public.commandes;
create policy "staff read commandes" on public.commandes for select to authenticated using (public.is_staff());
create policy "staff update commandes" on public.commandes for update to authenticated using (public.is_staff()) with check (public.is_staff());
-- Aucune policy anon sur commandes/produits/staff_emails : lecture anonyme = vide/refusée.

create or replace function public.set_commande_defaults()
returns trigger language plpgsql security definer set search_path=public as $$
begin
  if new.code_suivi is null or new.code_suivi='' then
    new.code_suivi := lpad((floor(random()*900000)+100000)::int::text,6,'0');
  end if;
  return new;
end $$;

drop trigger if exists trg_commande_defaults on public.commandes;
create trigger trg_commande_defaults before insert on public.commandes
for each row execute function public.set_commande_defaults();

create or replace function public.set_commande_numero()
returns trigger language plpgsql security definer set search_path=public as $$
begin
  if new.numero is null or new.numero='' then
    update public.commandes set numero='RS-'||new.id where id=new.id;
  end if;
  return new;
end $$;
drop trigger if exists trg_commande_numero on public.commandes;
create trigger trg_commande_numero after insert on public.commandes
for each row execute function public.set_commande_numero();

-- Vue publique minimale pour le site client : aucun accès direct à la table.
create or replace function public.produits_publics()
returns table(id bigint,nom text,categorie text,prix numeric,description text,disponible boolean)
language sql stable security definer set search_path=public as $$
  select id,nom,categorie,prix,description,disponible
  from public.produits order by categorie,nom;
$$;
revoke all on function public.produits_publics() from public;
grant execute on function public.produits_publics() to anon, authenticated;

-- Création commande client sans ouvrir la table aux anonymes.
-- Le total est recalculé côté serveur depuis les prix produits quand ils existent.
-- Si un prix est encore null, total reste null : l'équipe confirme le prix.
create or replace function public.creer_commande(
  p_client_nom text,p_client_tel text,p_retrait text,p_note text,p_articles jsonb
) returns table(numero text,code_suivi text,total numeric,statut text)
language plpgsql security definer set search_path=public as $$
declare v_id bigint; v_total numeric; v_missing_price boolean;
begin
  if p_articles is null or jsonb_typeof(p_articles)<>'array' or jsonb_array_length(p_articles)=0 then
    raise exception 'Commande vide';
  end if;
  if jsonb_array_length(p_articles)>50 then raise exception 'Commande trop grande'; end if;

  select bool_or(p.prix is null), sum(p.prix * greatest(1,least(99,coalesce((a->>'qte')::int,1))))
    into v_missing_price, v_total
  from jsonb_array_elements(p_articles) a
  join public.produits p on p.id=(a->>'id')::bigint and p.disponible=true;

  if v_total is null and not coalesce(v_missing_price,false) then
    raise exception 'Produit indisponible ou inconnu';
  end if;
  if coalesce(v_missing_price,false) then v_total:=null; end if;

  insert into public.commandes(client_nom,client_tel,retrait,note,articles,total,statut)
  values(trim(p_client_nom),trim(p_client_tel),coalesce(p_retrait,''),coalesce(p_note,''),p_articles,v_total,'pending')
  returning id into v_id;

  return query select c.numero,c.code_suivi,c.total,c.statut from public.commandes c where c.id=v_id;
end $$;
revoke all on function public.creer_commande(text,text,text,text,jsonb) from public;
grant execute on function public.creer_commande(text,text,text,text,jsonb) to anon, authenticated;

create or replace function public.suivi_commande(p_code text)
returns table(numero text,statut text,retrait text,total numeric,created_at timestamptz)
language sql stable security definer set search_path=public as $$
  select numero,statut,retrait,total,created_at from public.commandes
  where code_suivi=p_code order by created_at desc limit 1;
$$;
revoke all on function public.suivi_commande(text) from public;
grant execute on function public.suivi_commande(text) to anon, authenticated;

-- Produits réels du site actuel, prix volontairement null tant que non confirmés.
insert into public.produits(nom,categorie,prix,description,disponible)
select * from (values
('Assortiment de pâtisseries','Pâtisseries',null::numeric,'Le plaisir de goûter plusieurs douceurs marocaines.',true),
('Chebakia','Pâtisseries',null::numeric,'La douceur au miel que les habitués viennent chercher.',true),
('Gâteau à la pistache','Pâtisseries',null::numeric,'Un des favoris cités dans les avis clients.',true),
('Brick à la viande hachée','Salé',null::numeric,'L''encas salé croustillant.',true),
('Encas salés','Salé',null::numeric,'Des saveurs marocaines, sur place ou à emporter.',true),
('Thé marocain','Boissons',null::numeric,'Le thé qui accompagne les pâtisseries.',true)
) as v(nom,categorie,prix,description,disponible)
where not exists (select 1 from public.produits p where p.nom=v.nom);
