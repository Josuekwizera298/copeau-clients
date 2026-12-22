select companies.name, count(contacts.id) as contacts
from companies left join contacts on contacts.company_id = companies.id
group by companies.id, companies.name
order by contacts desc, companies.name;