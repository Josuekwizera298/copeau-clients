select contacts.last_name
from contacts
left join follow_ups on follow_ups.contact_id = contacts.id
where follow_ups.id is null
order by contacts.last_name;
