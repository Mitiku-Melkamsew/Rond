insert into public.users (auth_user_id, name, phone, is_general_admin, has_smartphone)
select id, 'Mitikku Melkamsew', '0984025634', true, true
from auth.users
where email = '0984025634@rond.local';