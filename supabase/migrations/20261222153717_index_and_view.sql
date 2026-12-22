create index follow_ups_due_on_idx on follow_ups (due_on);

create view contacts_overview as
select
  contacts.id as contact_id,
  contacts.first_name || ' ' || contacts.last_name as full_name,
  companies.name as company,
  count(follow_ups.id) as open_follow_ups
from contacts
left join companies on companies.id = contacts.company_id
left join follow_ups on follow_ups.contact_id = contacts.id and follow_ups.done = false
group by contacts.id, contacts.first_name, contacts.last_name, companies.name;
