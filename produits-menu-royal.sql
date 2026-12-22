-- Royal Saveurs : vraie carte (photo menu du 2026-12-22), prix exacts
-- A executer dans Supabase > SQL Editor (projet royal-saveurs-labege)
insert into public.produits(nom,categorie,prix,description,disponible) values
('Pastilla','Spécialités',8.5,'Poulet ou bœuf',true),
('Brick','Spécialités',5.9,'Pomme de terre · thon, poulet ou viande hachée',true),
('Tajines','Spécialités',11.5,'Boulettes de bœuf aux légumes · Bœuf aux pruneaux · Poulet aux olives',true),
('Couscous Royal','Spécialités',12.5,'Poulet · Bœuf · Merguez · Légumes',true),
('Pain Berbère','Accompagnements',2.5,'Moelleux à la semoule',true),
('Msemen Nature','Accompagnements',2.9,'',true),
('Msemen Farci','Accompagnements',3.9,'Farce aux légumes',true),
('Samoussa','Snacks',2.2,'Thon · Poulet · Viande hachée',true),
('Salade Niçoise','Snacks',4.9,'Riz · Thon · Maïs · Œuf · Légumes',true),
('Thé à la menthe','Boissons',1.4,'',true),
('Canette','Boissons',1.5,'',true),
('Pâtisseries orientales','Douceurs',2.0,'',true)
on conflict do nothing;
-- Mettre a jour prix/categorie/description si le produit existe deja
update public.produits set categorie='Spécialités', prix=8.5, description='Poulet ou bœuf', disponible=true where lower(nom)=lower('Pastilla');
update public.produits set categorie='Spécialités', prix=5.9, description='Pomme de terre · thon, poulet ou viande hachée', disponible=true where lower(nom)=lower('Brick');
update public.produits set categorie='Spécialités', prix=11.5, description='Boulettes de bœuf aux légumes · Bœuf aux pruneaux · Poulet aux olives', disponible=true where lower(nom)=lower('Tajines');
update public.produits set categorie='Spécialités', prix=12.5, description='Poulet · Bœuf · Merguez · Légumes', disponible=true where lower(nom)=lower('Couscous Royal');
update public.produits set categorie='Accompagnements', prix=2.5, description='Moelleux à la semoule', disponible=true where lower(nom)=lower('Pain Berbère');
update public.produits set categorie='Accompagnements', prix=2.9, description='', disponible=true where lower(nom)=lower('Msemen Nature');
update public.produits set categorie='Accompagnements', prix=3.9, description='Farce aux légumes', disponible=true where lower(nom)=lower('Msemen Farci');
update public.produits set categorie='Snacks', prix=2.2, description='Thon · Poulet · Viande hachée', disponible=true where lower(nom)=lower('Samoussa');
update public.produits set categorie='Snacks', prix=4.9, description='Riz · Thon · Maïs · Œuf · Légumes', disponible=true where lower(nom)=lower('Salade Niçoise');
update public.produits set categorie='Boissons', prix=1.4, description='', disponible=true where lower(nom)=lower('Thé à la menthe');
update public.produits set categorie='Boissons', prix=1.5, description='', disponible=true where lower(nom)=lower('Canette');
update public.produits set categorie='Douceurs', prix=2.0, description='', disponible=true where lower(nom)=lower('Pâtisseries orientales');
-- Anciens produits provisoires : masques du site client, gardes dans l'historique
update public.produits set disponible=false where nom in ('Assortiment de pâtisseries','Chebakia','Gâteau à la pistache','Brick à la viande hachée','Encas salés','Thé marocain');
