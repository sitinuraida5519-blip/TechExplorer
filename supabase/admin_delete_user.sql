create or replace function public.admin_delete_user(target_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null or not public.is_admin() then
    raise exception 'Akses admin diperlukan.';
  end if;

  if target_user_id = auth.uid() then
    raise exception 'Admin tidak dapat menghapus akunnya sendiri.';
  end if;

  delete from auth.users
  where id = target_user_id;

  if not found then
    raise exception 'Pengguna tidak ditemukan.';
  end if;
end;
$$;

revoke all on function public.admin_delete_user(uuid) from public, anon;
grant execute on function public.admin_delete_user(uuid) to authenticated;

notify pgrst, 'reload schema';
