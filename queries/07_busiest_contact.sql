select contacts.first_name, contacts.last_name, count(follow_ups.id) as follow_ups
from contacts
join follow_ups on follow_ups.contact_id = contacts.id
group by contacts.id, contacts.first_name, contacts.last_name
order by follow_ups desc
limit 1;
