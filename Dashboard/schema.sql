create schema apl_vault;
revoke all on schema apl_vault from public,anon,authenticated;
create table apl_vault.accounts(name text primary key,seen timestamptz not null,items jsonb not null);
create table apl_vault.history(id bigint generated always as identity primary key,name text not null,seen timestamptz not null,items jsonb not null);
create index apl_history_time on apl_vault.history(seen);
alter table apl_vault.accounts enable row level security;
alter table apl_vault.history enable row level security;
create function public.apl_update_v1(p_name text,p_items jsonb) returns boolean
language plpgsql security definer set search_path='' as $$
declare old_items jsonb; updated jsonb; diff jsonb='{}'; k text; v jsonb; ts timestamptz=now();
begin
 if p_name !~ '^[a-zA-Z0-9_]{1,20}$' or jsonb_typeof(p_items)<>'object' then return false; end if;
 insert into apl_vault.accounts values(p_name,ts,'{}') on conflict do nothing;
 select items into old_items from apl_vault.accounts where name=p_name for update;
 updated=old_items;
 for k,v in select * from jsonb_each(p_items) loop
 updated=updated||jsonb_build_object(k,jsonb_build_object('v',v,'t',ts));
 if old_items->k->'v' is distinct from v then diff=diff||jsonb_build_object(k,v); end if;
 end loop;
 update apl_vault.accounts set items=updated,seen=ts where name=p_name;
 if diff<>'{}' then
 insert into apl_vault.history(name,seen,items) values(p_name,ts,diff);
 delete from apl_vault.history where seen<ts-interval '7 days';
 end if;
 return true;
end $$;
create function public.apl_snapshot_v1() returns jsonb language sql stable security definer set search_path='' as $$
select jsonb_build_object('accounts',coalesce((select jsonb_agg(a order by seen desc) from apl_vault.accounts a),'[]'),'history',coalesce((select jsonb_agg(h order by id desc) from (select * from apl_vault.history order by id desc limit 250) h),'[]'))
$$;
revoke all on function public.apl_snapshot_v1(),public.apl_update_v1(text,jsonb) from public,anon,authenticated;
grant execute on function public.apl_snapshot_v1(),public.apl_update_v1(text,jsonb) to service_role;