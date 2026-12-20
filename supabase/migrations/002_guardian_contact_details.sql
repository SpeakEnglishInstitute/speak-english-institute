-- Speak English Institute | add family contact details
-- Run once in Supabase SQL Editor. Safe to run more than once.
alter table public.guardians
  add column if not exists guardian_name text,
  add column if not exists guardian_email text;

comment on column public.guardians.guardian_name is 'Name of the family contact, entered by the institute';
comment on column public.guardians.guardian_email is 'Email used by the linked Supabase Auth account';
