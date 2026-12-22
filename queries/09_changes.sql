insert into companies (name, city) values ('Scierie du Lac', 'Annecy');

update follow_ups
set done = true
where due_on < date '2026-03-01';

delete from contacts
where email = 'old@example.test';
