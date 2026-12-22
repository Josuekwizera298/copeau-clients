select contacts.first_name, contacts.last_name, companies.name 
as company
from contacts
left join companies on companies.id = contacts.company_id
order by contacts.last_name;