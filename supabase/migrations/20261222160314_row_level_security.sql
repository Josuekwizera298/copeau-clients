-- companies
alter table companies
  add column owner_id uuid not null default auth.uid() references auth.users (id) on delete cascade;

alter table companies enable row level security;

create policy "owners read their companies" on companies
  for select to authenticated
  using (owner_id = (select auth.uid()));

create policy "owners add their companies" on companies
  for insert to authenticated
  with check (owner_id = (select auth.uid()));

create policy "owners change their companies" on companies
  for update to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

create policy "owners delete their companies" on companies
  for delete to authenticated
  using (owner_id = (select auth.uid()));

-- contacts
alter table contacts
  add column owner_id uuid not null default auth.uid() references auth.users (id) on delete cascade;

alter table contacts enable row level security;

create policy "owners read their contacts" on contacts
  for select to authenticated
  using (owner_id = (select auth.uid()));

create policy "owners add their contacts" on contacts
  for insert to authenticated
  with check (owner_id = (select auth.uid()));

create policy "owners change their contacts" on contacts
  for update to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

create policy "owners delete their contacts" on contacts
  for delete to authenticated
  using (owner_id = (select auth.uid()));

-- follow_ups
alter table follow_ups
  add column owner_id uuid not null default auth.uid() references auth.users (id) on delete cascade;

alter table follow_ups enable row level security;

create policy "owners read their follow_ups" on follow_ups
  for select to authenticated
  using (owner_id = (select auth.uid()));

create policy "owners add their follow_ups" on follow_ups
  for insert to authenticated
  with check (owner_id = (select auth.uid()));

create policy "owners change their follow_ups" on follow_ups
  for update to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

create policy "owners delete their follow_ups" on follow_ups
  for delete to authenticated
  using (owner_id = (select auth.uid()));

-- grants: signed-in users only, nothing for anon
grant select, insert, update, delete on companies, contacts, follow_ups to authenticated;
grant select on contacts_overview to authenticated;

-- the view reads the tables with the rights of the person who reads it
alter view contacts_overview set (security_invoker = true);
