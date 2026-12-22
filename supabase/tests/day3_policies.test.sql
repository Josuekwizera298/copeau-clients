-- Day 3: row level security. Ana and Ben are the two users of the day 3 seed.
-- Each line below is one check; its last text is the name you see in CI when it fails.
--
-- How a test becomes Ana: `set local role authenticated` makes the following statements run
-- as the API's signed-in role (so the policies apply), and request.jwt.claims holds what her
-- sign-in token would say. auth.uid() reads "sub" from it: that is how a policy knows who asks.
-- `reset role` goes back to the test's own role, which policies do not restrict.
begin;
select plan(48);

-- row level security is on
select ok((select relrowsecurity from pg_class where oid = 'public.companies'::regclass),
  'row level security is enabled on companies');
select ok((select relrowsecurity from pg_class where oid = 'public.contacts'::regclass),
  'row level security is enabled on contacts');
select ok((select relrowsecurity from pg_class where oid = 'public.follow_ups'::regclass),
  'row level security is enabled on follow_ups');

-- the API's signed-in role may use the tables at all: new tables get no rights for the API's
-- roles until a grant gives them (then the policies decide which rows)
select ok(
  has_table_privilege('authenticated', 'public.companies', 'select')
  and has_table_privilege('authenticated', 'public.companies', 'insert')
  and has_table_privilege('authenticated', 'public.companies', 'update')
  and has_table_privilege('authenticated', 'public.companies', 'delete'),
  'authenticated may read and write companies (needs grant select, insert, update, delete on companies to authenticated)');
select ok(
  has_table_privilege('authenticated', 'public.contacts', 'select')
  and has_table_privilege('authenticated', 'public.contacts', 'insert')
  and has_table_privilege('authenticated', 'public.contacts', 'update')
  and has_table_privilege('authenticated', 'public.contacts', 'delete'),
  'authenticated may read and write contacts (needs grant select, insert, update, delete on contacts to authenticated)');
select ok(
  has_table_privilege('authenticated', 'public.follow_ups', 'select')
  and has_table_privilege('authenticated', 'public.follow_ups', 'insert')
  and has_table_privilege('authenticated', 'public.follow_ups', 'update')
  and has_table_privilege('authenticated', 'public.follow_ups', 'delete'),
  'authenticated may read and write follow_ups (needs grant select, insert, update, delete on follow_ups to authenticated)');
select ok(has_table_privilege('authenticated', 'public.contacts_overview', 'select'),
  'authenticated may read contacts_overview (needs grant select on contacts_overview to authenticated)');

-- Ana signs in
set local role authenticated;
set local request.jwt.claims to '{"sub": "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa", "role": "authenticated"}';

-- she sees her rows and only hers
select is((select count(*)::int from companies), 4, 'Ana sees her 4 companies');
select is((select count(*)::int from contacts), 9, 'Ana sees her 9 contacts');
select is((select count(*)::int from follow_ups), 17, 'Ana sees her 17 follow-ups');
select is((select count(*)::int from contacts_overview), 9, 'Ana sees her 9 contacts in contacts_overview');
select is_empty($$ select 1 from companies where owner_id <> auth.uid() $$, 'Ana sees none of Ben''s companies');
select is_empty($$ select 1 from contacts where owner_id <> auth.uid() $$, 'Ana sees none of Ben''s contacts');
select is_empty($$ select 1 from follow_ups where owner_id <> auth.uid() $$, 'Ana sees none of Ben''s follow-ups');
select is_empty($$ select 1 from contacts_overview where full_name = 'Hugo Moreau' $$,
  'Ana does not see Ben''s contact Hugo Moreau in contacts_overview');

-- she tries to change and delete Ben's rows (checked below, once back as the test's role)
update companies set city = 'Changed by Ana' where owner_id = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
update contacts set phone = 'Changed by Ana' where owner_id = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
update follow_ups set note = 'Changed by Ana' where owner_id = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
delete from follow_ups where owner_id = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
delete from contacts where owner_id = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
delete from companies where owner_id = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';

-- she can change and delete her own rows. Without an update or a delete policy, the statement
-- runs without an error but changes nothing: the check after it is the one that fails.
select lives_ok($$ update companies set city = 'Villeurbanne Centre' where name = 'Parquets Vidal' $$,
  'Ana runs an update on one of her companies');
select is((select city from companies where name = 'Parquets Vidal'), 'Villeurbanne Centre',
  'Ana can change one of her companies (needs an update policy on companies)');
select lives_ok($$ update contacts set phone = '04 00 00 00 00' where email = 'paul.durand@example.test' $$,
  'Ana runs an update on one of her contacts');
select is((select phone from contacts where email = 'paul.durand@example.test'), '04 00 00 00 00',
  'Ana can change one of her contacts (needs an update policy on contacts)');
select lives_ok($$ update follow_ups set note = 'Moved to June' where due_on = '2026-05-18' $$,
  'Ana runs an update on one of her follow-ups');
select is((select note from follow_ups where due_on = '2026-05-18'), 'Moved to June',
  'Ana can change one of her follow-ups (needs an update policy on follow_ups)');
select lives_ok($$ delete from companies where name = 'Scierie Morel' $$,
  'Ana runs a delete on one of her companies');
select is_empty($$ select 1 from companies where name = 'Scierie Morel' $$,
  'Ana can delete one of her companies (needs a delete policy on companies)');
select lives_ok($$ delete from contacts where email = 'sophie.lambert@example.test' $$,
  'Ana runs a delete on one of her contacts');
select is_empty($$ select 1 from contacts where email = 'sophie.lambert@example.test' $$,
  'Ana can delete one of her contacts (needs a delete policy on contacts)');
select lives_ok($$ delete from follow_ups where due_on = '2026-12-01' $$,
  'Ana runs a delete on one of her follow-ups');
select is_empty($$ select 1 from follow_ups where due_on = '2026-12-01' $$,
  'Ana can delete one of her follow-ups (needs a delete policy on follow_ups)');

-- she can add rows (insert policies), and a row she adds without owner_id is hers
select lives_ok($$ insert into companies (name, city) values ('Atelier Ana', 'Lyon') $$,
  'Ana can add a company (needs an insert policy on companies)');
select lives_ok(
  $$ insert into contacts (first_name, last_name, email) values ('Zoé', 'Arnaud', 'zoe.arnaud@example.test') $$,
  'Ana can add a contact (needs an insert policy on contacts)');
select lives_ok(
  $$ insert into follow_ups (contact_id, kind, due_on)
     values ((select id from contacts where email = 'zoe.arnaud@example.test'), 'call', '2026-12-24') $$,
  'Ana can add a follow-up (needs an insert policy on follow_ups)');
select is((select owner_id from companies where name = 'Atelier Ana'), auth.uid(),
  'a company Ana adds without owner_id belongs to her');

-- she cannot add a row owned by Ben (42501: the row violates a row level security policy)
select throws_ok(
  $$ insert into companies (name, city, owner_id)
     values ('Atelier Ben', 'Lyon', 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb') $$,
  '42501', null, 'Ana cannot add a company owned by Ben');
select throws_ok(
  $$ insert into contacts (first_name, last_name, email, owner_id)
     values ('Bob', 'Ben', 'bob@example.test', 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb') $$,
  '42501', null, 'Ana cannot add a contact owned by Ben');
select throws_ok(
  $$ insert into follow_ups (contact_id, kind, due_on, owner_id)
     values ((select id from contacts where email = 'paul.durand@example.test'), 'call', '2026-12-24',
             'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb') $$,
  '42501', null, 'Ana cannot add a follow-up owned by Ben');

-- she cannot give her rows to Ben. No where clause on purpose: a where that reads a column
-- would also make PostgreSQL check the new row against the select policy, which would hide
-- an update policy whose with check lets anything through.
select throws_ok(
  $$ update companies set owner_id = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb' $$,
  '42501', null, 'Ana cannot give her companies to Ben');
select throws_ok(
  $$ update contacts set owner_id = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb' $$,
  '42501', null, 'Ana cannot give her contacts to Ben');
select throws_ok(
  $$ update follow_ups set owner_id = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb' $$,
  '42501', null, 'Ana cannot give her follow-ups to Ben');

-- back to the test's own role: Ben's rows are all there, unchanged
reset role;
select is((select count(*)::int from companies where owner_id = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'), 2,
  'Ben still has his 2 companies (Ana could not delete them)');
select is((select count(*)::int from contacts where owner_id = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'), 5,
  'Ben still has his 5 contacts (Ana could not delete them)');
select is((select count(*)::int from follow_ups where owner_id = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'), 7,
  'Ben still has his 7 follow-ups (Ana could not delete them)');
select is_empty($$ select 1 from companies where city = 'Changed by Ana' $$, 'Ana could not change Ben''s companies');
select is_empty($$ select 1 from contacts where phone = 'Changed by Ana' $$, 'Ana could not change Ben''s contacts');
select is_empty($$ select 1 from follow_ups where note = 'Changed by Ana' $$, 'Ana could not change Ben''s follow-ups');
select is((select owner_id from contacts where email = 'paul.durand@example.test'),
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'::uuid, 'Paul Durand still belongs to Ana');

-- nobody signed in: the anon role sees no row, whether it has no grant on the table at all
-- or the policies hide every row. visible_rows counts the rows the current role can read,
-- and 0 when it is not allowed to read the table.
create function pg_temp.visible_rows(relation text) returns bigint
language plpgsql as $$
declare
  n bigint;
begin
  execute 'select count(*) from ' || relation into n;
  return n;
exception when insufficient_privilege then
  return 0;
end;
$$;
set local role anon;
set local request.jwt.claims to '{"role": "anon"}';
select is(pg_temp.visible_rows('companies'), 0::bigint, 'anon sees no company');
select is(pg_temp.visible_rows('contacts'), 0::bigint, 'anon sees no contact');
select is(pg_temp.visible_rows('follow_ups'), 0::bigint, 'anon sees no follow-up');
select is(pg_temp.visible_rows('contacts_overview'), 0::bigint, 'anon sees nothing in contacts_overview');
reset role;

select * from finish();
rollback;
