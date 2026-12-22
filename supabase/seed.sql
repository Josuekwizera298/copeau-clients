-- Sample data for the day 3 schema: the same rows as day 1, each one owned by a user.
-- `supabase db start` loads it after the migrations. On a hosted project, run it in the
-- SQL editor once the two users exist: the first statement empties the three tables.
truncate follow_ups, contacts, companies restart identity;

-- Two users who can sign in on a local Supabase (password: copeau-dev-password).
-- On a hosted project, skip this statement: create ana@example.test and ben@example.test
-- under Authentication > Users instead.
insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change)
values
  ('00000000-0000-0000-0000-000000000000', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', 'authenticated',
   'authenticated', 'ana@example.test', extensions.crypt('copeau-dev-password', extensions.gen_salt('bf')),
   now(), '{"provider": "email", "providers": ["email"]}', '{}', now(), now(), '', '', '', ''),
  ('00000000-0000-0000-0000-000000000000', 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb', 'authenticated',
   'authenticated', 'ben@example.test', extensions.crypt('copeau-dev-password', extensions.gen_salt('bf')),
   now(), '{"provider": "email", "providers": ["email"]}', '{}', now(), now(), '', '', '', '');

-- owner_id is left out below: its default, auth.uid(), reads the user from
-- request.jwt.claims, the setting a signed-in request carries. Ana first, then Ben.
select set_config('request.jwt.claims',
  json_build_object('sub', (select id from auth.users where email = 'ana@example.test'))::text, false);

insert into companies (name, city) values
  ('Menuiserie Roche', 'Lyon'),
  ('Charpentes Martel', 'Grenoble'),
  ('Parquets Vidal', 'Villeurbanne'),
  ('Scierie Morel', 'Saint-Étienne');

insert into contacts (company_id, first_name, last_name, email, phone) values
  ((select id from companies where name = 'Menuiserie Roche'), 'Paul', 'Durand', 'paul.durand@example.test', '04 72 10 20 30'),
  ((select id from companies where name = 'Menuiserie Roche'), 'Claire', 'Blanc', 'claire.blanc@example.test', '04 72 10 20 31'),
  ((select id from companies where name = 'Charpentes Martel'), 'Julien', 'Faure', 'julien.faure@example.test', '04 76 50 60 70'),
  ((select id from companies where name = 'Charpentes Martel'), 'Sophie', 'Lambert', 'sophie.lambert@example.test', null),
  ((select id from companies where name = 'Charpentes Martel'), 'Antoine', 'Perrin', 'antoine.perrin@example.test', '04 76 50 60 71'),
  ((select id from companies where name = 'Parquets Vidal'), 'Nicolas', 'Fontaine', 'nicolas.fontaine@example.test', '04 78 85 96 07'),
  ((select id from companies where name = 'Menuiserie Roche'), 'Manon', 'Girard', 'manon.girard@example.test', '06 34 56 78 90'),
  (null, 'Thomas', 'Mercier', 'old@example.test', '06 45 67 89 01'),
  ((select id from companies where name = 'Charpentes Martel'), 'Lucas', 'Henry', 'lucas.henry@example.test', null);

insert into follow_ups (contact_id, kind, due_on, done, note) values
  ((select id from contacts where email = 'paul.durand@example.test'), 'call', '2026-03-12', true, 'Devis pour l''escalier en chêne'),
  ((select id from contacts where email = 'paul.durand@example.test'), 'meeting', '2026-05-18', false, 'Visite de l''atelier'),
  ((select id from contacts where email = 'julien.faure@example.test'), 'call', '2026-02-09', false, 'Facture impayée'),
  ((select id from contacts where email = 'paul.durand@example.test'), 'email', '2026-09-10', false, null),
  ((select id from contacts where email = 'nicolas.fontaine@example.test'), 'call', '2026-01-08', true, 'Vœux de nouvelle année'),
  ((select id from contacts where email = 'manon.girard@example.test'), 'meeting', '2026-10-21', false, 'Bibliothèque sur place'),
  ((select id from contacts where email = 'claire.blanc@example.test'), 'email', '2026-02-24', false, 'Échantillons de bois'),
  ((select id from contacts where email = 'old@example.test'), 'call', '2026-05-05', false, 'Vérifier la nouvelle adresse'),
  ((select id from contacts where email = 'antoine.perrin@example.test'), 'email', '2026-06-30', true, null),
  ((select id from contacts where email = 'paul.durand@example.test'), 'call', '2026-11-03', false, 'Commande de fin d''année'),
  ((select id from contacts where email = 'lucas.henry@example.test'), 'meeting', '2026-03-27', true, 'Relevé de la charpente'),
  ((select id from contacts where email = 'julien.faure@example.test'), 'meeting', '2026-12-01', false, 'Projets 2027'),
  ((select id from contacts where email = 'claire.blanc@example.test'), 'meeting', '2026-09-28', false, 'Montrer la table finie'),
  ((select id from contacts where email = 'paul.durand@example.test'), 'email', '2026-01-14', true, 'Remerciements'),
  ((select id from contacts where email = 'nicolas.fontaine@example.test'), 'email', '2026-05-26', false, 'Tarifs parquet'),
  ((select id from contacts where email = 'antoine.perrin@example.test'), 'call', '2026-04-03', false, 'Longueurs des poutres'),
  ((select id from contacts where email = 'manon.girard@example.test'), 'call', '2026-07-22', true, null);

select set_config('request.jwt.claims',
  json_build_object('sub', (select id from auth.users where email = 'ben@example.test'))::text, false);

insert into companies (name, city) values
  ('Atelier Bois Clair', 'Lyon'),
  ('Agencement Lefort', 'Chambéry');

insert into contacts (company_id, first_name, last_name, email, phone) values
  ((select id from companies where name = 'Atelier Bois Clair'), 'Hugo', 'Moreau', 'hugo.moreau@example.test', '06 12 34 56 78'),
  ((select id from companies where name = 'Atelier Bois Clair'), 'Léa', 'Garnier', 'lea.garnier@example.test', '06 23 45 67 89'),
  ((select id from companies where name = 'Agencement Lefort'), 'Camille', 'Roux', 'camille.roux@example.test', '04 79 33 44 55'),
  (null, 'Chloé', 'Vasseur', 'chloe.vasseur@example.test', null),
  ((select id from companies where name = 'Agencement Lefort'), 'Inès', 'Picard', 'ines.picard@example.test', '04 79 33 44 56');

insert into follow_ups (contact_id, kind, due_on, done, note) values
  ((select id from contacts where email = 'hugo.moreau@example.test'), 'email', '2026-01-20', true, 'Envoyer le catalogue 2026'),
  ((select id from contacts where email = 'lea.garnier@example.test'), 'meeting', '2026-07-02', false, null),
  ((select id from contacts where email = 'camille.roux@example.test'), 'email', '2026-04-15', false, 'Plans de la cuisine'),
  ((select id from contacts where email = 'hugo.moreau@example.test'), 'call', '2026-08-14', false, null),
  ((select id from contacts where email = 'lea.garnier@example.test'), 'email', '2026-02-02', true, 'Date de livraison'),
  ((select id from contacts where email = 'camille.roux@example.test'), 'call', '2026-06-12', true, null),
  ((select id from contacts where email = 'hugo.moreau@example.test'), 'meeting', '2026-11-19', false, 'Agencement de la boutique');

select set_config('request.jwt.claims', '', false);
