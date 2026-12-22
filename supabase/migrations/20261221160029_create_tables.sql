create table companies (
  id bigint generated always as identity primary key,
  name text not null unique,
  city text,
  created_at timestamptz not null default now()
);

create table contacts (
  id bigint generated always as identity primary key,
  company_id bigint references companies (id) on delete set null,
  first_name text not null,
  last_name text not null,
  email text not null unique check (email like '%@%'),
  phone text,
  created_at timestamptz not null default now()
);

create table follow_ups (
  id bigint generated always as identity primary key,
  contact_id bigint not null references contacts (id) on delete cascade,
  kind text not null check (kind in ('call', 'email', 'meeting')),
  note text,
  due_on date not null,
  done boolean not null default false,
  created_at timestamptz not null default now()
);
