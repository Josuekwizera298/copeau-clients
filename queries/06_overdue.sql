
select contacts.last_name, follow_ups.due_on
from follow_ups
join contacts on contacts.id = follow_ups.contact_id
where follow_ups.done = false
  and follow_ups.due_on < date '2026-06-01'
order by follow_ups.due_on, contacts.last_name;
