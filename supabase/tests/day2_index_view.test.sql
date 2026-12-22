-- Day 2: the index on follow_ups (due_on) and the view contacts_overview.
-- Each line below is one check; its last text is the name you see in CI when it fails.
begin;
select plan(6);

-- the index
select has_index('public', 'follow_ups', 'follow_ups_due_on_idx', array['due_on'],
  'index follow_ups_due_on_idx is on follow_ups (due_on)');

-- the view: exactly four columns
select has_view('public', 'contacts_overview', 'view contacts_overview exists');
select columns_are('public', 'contacts_overview',
  array['contact_id', 'full_name', 'company', 'open_follow_ups'],
  'contacts_overview has exactly the columns contact_id, full_name, company, open_follow_ups');

-- the view: the right numbers for two contacts of the seed
select results_eq(
  $$ select full_name, company, open_follow_ups::int from contacts_overview where full_name = 'Paul Durand' $$,
  $$ values ('Paul Durand'::text, 'Menuiserie Roche'::text, 3) $$,
  'Paul Durand: company Menuiserie Roche, 3 open follow-ups'
);
select results_eq(
  $$ select full_name, company, open_follow_ups::int from contacts_overview where full_name = 'Chloé Vasseur' $$,
  $$ values ('Chloé Vasseur'::text, null::text, 0) $$,
  'Chloé Vasseur: no company (null), 0 open follow-ups'
);
select results_eq(
  $$ select contact_id from contacts_overview where full_name = 'Paul Durand' $$,
  $$ select id from contacts where email = 'paul.durand@example.test' $$,
  'contact_id is the id of the contact'
);

select * from finish();
rollback;
