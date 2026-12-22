select follow_ups.due_on, follow_ups.kind, contacts.last_name
from follow_ups
join contacts on contacts.id = follow_ups.contact_id
where follow_ups.done = false
order by follow_ups.due_on, follow_ups.id;