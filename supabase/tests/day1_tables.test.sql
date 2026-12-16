-- Day 1: the three tables, their columns, keys and constraints.
-- Each line below is one check; its last text is the name you see in CI when it fails.
-- Everything runs in a transaction that is rolled back: the data is left as it was.
begin;
select plan(53);

-- the tables
select has_table('public', 'companies', 'table companies exists');
select has_table('public', 'contacts', 'table contacts exists');
select has_table('public', 'follow_ups', 'table follow_ups exists');

-- companies: columns and types
select col_type_is('public', 'companies', 'id', 'bigint', 'companies.id is a bigint');
select col_type_is('public', 'companies', 'name', 'text', 'companies.name is text');
select col_not_null('public', 'companies', 'name', 'companies.name is not null');
select col_type_is('public', 'companies', 'city', 'text', 'companies.city is text');
select col_is_null('public', 'companies', 'city', 'companies.city may be null');
select col_type_is('public', 'companies', 'created_at', 'timestamp with time zone', 'companies.created_at is a timestamptz');
select col_not_null('public', 'companies', 'created_at', 'companies.created_at is not null');

-- contacts: columns and types
select col_type_is('public', 'contacts', 'id', 'bigint', 'contacts.id is a bigint');
select col_type_is('public', 'contacts', 'company_id', 'bigint', 'contacts.company_id is a bigint');
select col_is_null('public', 'contacts', 'company_id', 'contacts.company_id may be null (a contact without a company)');
select col_type_is('public', 'contacts', 'first_name', 'text', 'contacts.first_name is text');
select col_not_null('public', 'contacts', 'first_name', 'contacts.first_name is not null');
select col_type_is('public', 'contacts', 'last_name', 'text', 'contacts.last_name is text');
select col_not_null('public', 'contacts', 'last_name', 'contacts.last_name is not null');
select col_type_is('public', 'contacts', 'email', 'text', 'contacts.email is text');
select col_not_null('public', 'contacts', 'email', 'contacts.email is not null');
select col_type_is('public', 'contacts', 'phone', 'text', 'contacts.phone is text');
select col_is_null('public', 'contacts', 'phone', 'contacts.phone may be null');
select col_type_is('public', 'contacts', 'created_at', 'timestamp with time zone', 'contacts.created_at is a timestamptz');
select col_not_null('public', 'contacts', 'created_at', 'contacts.created_at is not null');

-- follow_ups: columns and types
select col_type_is('public', 'follow_ups', 'id', 'bigint', 'follow_ups.id is a bigint');
select col_type_is('public', 'follow_ups', 'contact_id', 'bigint', 'follow_ups.contact_id is a bigint');
select col_not_null('public', 'follow_ups', 'contact_id', 'follow_ups.contact_id is not null');
select col_type_is('public', 'follow_ups', 'kind', 'text', 'follow_ups.kind is text');
select col_not_null('public', 'follow_ups', 'kind', 'follow_ups.kind is not null');
select col_type_is('public', 'follow_ups', 'note', 'text', 'follow_ups.note is text');
select col_is_null('public', 'follow_ups', 'note', 'follow_ups.note may be null');
select col_type_is('public', 'follow_ups', 'due_on', 'date', 'follow_ups.due_on is a date');
select col_not_null('public', 'follow_ups', 'due_on', 'follow_ups.due_on is not null');
select col_type_is('public', 'follow_ups', 'done', 'boolean', 'follow_ups.done is a boolean');
select col_not_null('public', 'follow_ups', 'done', 'follow_ups.done is not null');
select col_type_is('public', 'follow_ups', 'created_at', 'timestamp with time zone', 'follow_ups.created_at is a timestamptz');
select col_not_null('public', 'follow_ups', 'created_at', 'follow_ups.created_at is not null');

-- primary keys: an id the database numbers itself
select col_is_pk('public', 'companies', 'id', 'companies.id is the primary key');
select col_is_pk('public', 'contacts', 'id', 'contacts.id is the primary key');
select col_is_pk('public', 'follow_ups', 'id', 'follow_ups.id is the primary key');
select ok(
  (select count(*) = 3 and bool_and(identity_generation = 'ALWAYS')
   from information_schema.columns
   where table_schema = 'public' and column_name = 'id'
     and table_name in ('companies', 'contacts', 'follow_ups')),
  'the three ids are generated always as identity'
);

-- foreign keys
select fk_ok('public', 'contacts', 'company_id', 'public', 'companies', 'id',
  'contacts.company_id references companies (id)');
select fk_ok('public', 'follow_ups', 'contact_id', 'public', 'contacts', 'id',
  'follow_ups.contact_id references contacts (id)');

-- unique
select col_is_unique('public', 'companies', 'name', 'companies.name is unique');
select col_is_unique('public', 'contacts', 'email', 'contacts.email is unique');

-- defaults
select col_default_is('public', 'companies', 'created_at', 'now()', 'companies.created_at defaults to now()');
select col_default_is('public', 'contacts', 'created_at', 'now()', 'contacts.created_at defaults to now()');
select col_default_is('public', 'follow_ups', 'created_at', 'now()', 'follow_ups.created_at defaults to now()');
select col_default_is('public', 'follow_ups', 'done', 'false', 'follow_ups.done defaults to false');

-- the two check constraints (23514 is PostgreSQL's code for "violates check constraint")
select throws_ok(
  $$ update contacts set email = 'paul.durand.example.test' where email = 'paul.durand@example.test' $$,
  '23514', null, 'an email without @ is refused');
select throws_ok(
  $$ update follow_ups set kind = 'fax' where kind = 'call' $$,
  '23514', null, 'a follow-up kind other than call, email or meeting is refused');

-- delete behaviour: on delete set null, on delete cascade
delete from companies where name = 'Menuiserie Roche';
select results_eq(
  $$ select count(*)::int from contacts where email = 'paul.durand@example.test' and company_id is null $$,
  array[1],
  'deleting a company keeps its contacts, with no company (on delete set null)'
);
create temporary table paul_follow_ups as
  select follow_ups.id from follow_ups
  join contacts on contacts.id = follow_ups.contact_id
  where contacts.email = 'paul.durand@example.test';
select isnt_empty('select id from paul_follow_ups', 'Paul Durand has follow-ups in the seed');
delete from contacts where email = 'paul.durand@example.test';
select is_empty(
  $$ select id from follow_ups where id in (select id from paul_follow_ups) $$,
  'deleting a contact deletes its follow-ups (on delete cascade)'
);

select * from finish();
rollback;
