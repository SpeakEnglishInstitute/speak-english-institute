-- Speak English Institute | Student portal database
-- Run this script in the Supabase SQL Editor of a NEW project.
-- It creates structure and access rules only. Do not add real student data until
-- the portal has been connected and access tests have passed.

begin;

create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to authenticated;

-- Roles are assigned by the institute from the Supabase SQL Editor.
create table if not exists public.user_roles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null check (role in ('admin', 'family')) default 'family',
  created_at timestamptz not null default pg_catalog.now()
);

create table if not exists public.students (
  id uuid primary key default gen_random_uuid(),
  full_name text not null,
  document_number text not null unique,
  course text not null,
  group_name text not null,
  is_active boolean not null default true,
  created_at timestamptz not null default pg_catalog.now(),
  updated_at timestamptz not null default pg_catalog.now()
);

-- One family account can be linked to one or more students.
-- A student can be linked to multiple family accounts.
create table if not exists public.guardians (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  student_id uuid not null references public.students(id) on delete cascade,
  guardian_name text,
  guardian_email text,
  relationship text,
  created_at timestamptz not null default pg_catalog.now(),
  unique (user_id, student_id)
);

create table if not exists public.fee_records (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students(id) on delete cascade,
  concept text not null check (concept in ('Cuota', 'Matrícula', 'Cuadernillo', 'Otro')),
  period_label text not null,
  amount numeric(12,2) not null check (amount >= 0),
  status text not null check (status in ('Pendiente', 'Abonado', 'Vencido', 'Parcial')),
  due_date date,
  paid_at date,
  visible_to_family boolean not null default false,
  created_at timestamptz not null default pg_catalog.now(),
  updated_at timestamptz not null default pg_catalog.now()
);

create table if not exists public.exam_results (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students(id) on delete cascade,
  exam_name text not null,
  period_label text not null,
  written_grade numeric(5,2),
  oral_grade numeric(5,2),
  final_grade numeric(5,2),
  teacher_feedback text,
  visible_to_family boolean not null default false,
  published_at timestamptz,
  created_at timestamptz not null default pg_catalog.now(),
  updated_at timestamptz not null default pg_catalog.now()
);

create table if not exists public.student_reports (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students(id) on delete cascade,
  period_label text not null,
  classes_count integer check (classes_count is null or classes_count >= 0),
  absences_count integer check (absences_count is null or absences_count >= 0),
  tasks_summary text,
  progress_summary text,
  teacher_comment text,
  visible_to_family boolean not null default false,
  published_at timestamptz,
  created_at timestamptz not null default pg_catalog.now(),
  updated_at timestamptz not null default pg_catalog.now(),
  check (
    classes_count is null
    or absences_count is null
    or absences_count <= classes_count
  )
);

create table if not exists public.exam_dates (
  id uuid primary key default gen_random_uuid(),
  course text not null,
  group_name text not null,
  title text not null,
  exam_type text,
  exam_date date not null,
  starts_at time,
  contents text,
  modality text,
  visible_to_family boolean not null default false,
  created_at timestamptz not null default pg_catalog.now(),
  updated_at timestamptz not null default pg_catalog.now()
);

create index if not exists idx_guardians_user_id on public.guardians(user_id);
create index if not exists idx_guardians_student_id on public.guardians(student_id);
create index if not exists idx_students_group_name on public.students(group_name);
create index if not exists idx_fee_records_student_id on public.fee_records(student_id);
create index if not exists idx_exam_results_student_id on public.exam_results(student_id);
create index if not exists idx_student_reports_student_id on public.student_reports(student_id);
create index if not exists idx_exam_dates_group_date on public.exam_dates(group_name, exam_date);

-- Helper functions run with database-owner permissions so RLS checks can look
-- up a family's links without causing recursive RLS evaluation.
create or replace function private.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.user_roles r
    where r.user_id = (select auth.uid())
      and r.role = 'admin'
  );
$$;

create or replace function private.can_access_student(p_student_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.guardians g
    join public.students s on s.id = g.student_id
    where g.user_id = (select auth.uid())
      and g.student_id = p_student_id
      and s.is_active = true
  );
$$;

create or replace function private.can_access_group(p_group_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.guardians g
    join public.students s on s.id = g.student_id
    where g.user_id = (select auth.uid())
      and s.group_name = p_group_name
      and s.is_active = true
  );
$$;

create or replace function private.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := pg_catalog.now();
  return new;
end;
$$;

grant execute on function private.is_admin() to authenticated;
grant execute on function private.can_access_student(uuid) to authenticated;
grant execute on function private.can_access_group(text) to authenticated;

drop trigger if exists students_set_updated_at on public.students;
create trigger students_set_updated_at
before update on public.students
for each row execute function private.set_updated_at();

drop trigger if exists fee_records_set_updated_at on public.fee_records;
create trigger fee_records_set_updated_at
before update on public.fee_records
for each row execute function private.set_updated_at();

drop trigger if exists exam_results_set_updated_at on public.exam_results;
create trigger exam_results_set_updated_at
before update on public.exam_results
for each row execute function private.set_updated_at();

drop trigger if exists student_reports_set_updated_at on public.student_reports;
create trigger student_reports_set_updated_at
before update on public.student_reports
for each row execute function private.set_updated_at();

drop trigger if exists exam_dates_set_updated_at on public.exam_dates;
create trigger exam_dates_set_updated_at
before update on public.exam_dates
for each row execute function private.set_updated_at();

-- RLS is enabled on every table. There are no policies for anonymous visitors.
alter table public.user_roles enable row level security;
alter table public.students enable row level security;
alter table public.guardians enable row level security;
alter table public.fee_records enable row level security;
alter table public.exam_results enable row level security;
alter table public.student_reports enable row level security;
alter table public.exam_dates enable row level security;

-- Remove default API access before granting only what is needed.
revoke all on table
  public.user_roles,
  public.students,
  public.guardians,
  public.fee_records,
  public.exam_results,
  public.student_reports,
  public.exam_dates
from anon, authenticated;

grant select on table
  public.user_roles,
  public.students,
  public.guardians,
  public.fee_records,
  public.exam_results,
  public.student_reports,
  public.exam_dates
to authenticated;

-- Authenticated users receive write privileges at the SQL level, but RLS
-- restricts all data changes to the institute administrator.
grant insert, update, delete on table
  public.students,
  public.guardians,
  public.fee_records,
  public.exam_results,
  public.student_reports,
  public.exam_dates
to authenticated;

-- User roles are created/changed only from the Supabase SQL Editor.
-- No client-side INSERT/UPDATE/DELETE permission is granted on user_roles.

drop policy if exists "Users read own role" on public.user_roles;
create policy "Users read own role"
on public.user_roles for select to authenticated
using (user_id = (select auth.uid()) or (select private.is_admin()));

drop policy if exists "Families read linked active students" on public.students;
create policy "Families read linked active students"
on public.students for select to authenticated
using ((select private.can_access_student(id)) or (select private.is_admin()));

drop policy if exists "Admins manage students" on public.students;
create policy "Admins manage students"
on public.students for all to authenticated
using ((select private.is_admin()))
with check ((select private.is_admin()));

drop policy if exists "Users read own student links" on public.guardians;
create policy "Users read own student links"
on public.guardians for select to authenticated
using (user_id = (select auth.uid()) or (select private.is_admin()));

drop policy if exists "Admins manage student links" on public.guardians;
create policy "Admins manage student links"
on public.guardians for all to authenticated
using ((select private.is_admin()))
with check ((select private.is_admin()));

drop policy if exists "Families read published own fees" on public.fee_records;
create policy "Families read published own fees"
on public.fee_records for select to authenticated
using (
  visible_to_family = true
  and (select private.can_access_student(student_id))
);

drop policy if exists "Admins manage fees" on public.fee_records;
create policy "Admins manage fees"
on public.fee_records for all to authenticated
using ((select private.is_admin()))
with check ((select private.is_admin()));

drop policy if exists "Families read published own exam results" on public.exam_results;
create policy "Families read published own exam results"
on public.exam_results for select to authenticated
using (
  visible_to_family = true
  and (select private.can_access_student(student_id))
);

drop policy if exists "Admins manage exam results" on public.exam_results;
create policy "Admins manage exam results"
on public.exam_results for all to authenticated
using ((select private.is_admin()))
with check ((select private.is_admin()));

drop policy if exists "Families read published own reports" on public.student_reports;
create policy "Families read published own reports"
on public.student_reports for select to authenticated
using (
  visible_to_family = true
  and (select private.can_access_student(student_id))
);

drop policy if exists "Admins manage reports" on public.student_reports;
create policy "Admins manage reports"
on public.student_reports for all to authenticated
using ((select private.is_admin()))
with check ((select private.is_admin()));

drop policy if exists "Families read published exam dates for their group" on public.exam_dates;
create policy "Families read published exam dates for their group"
on public.exam_dates for select to authenticated
using (
  visible_to_family = true
  and (select private.can_access_group(group_name))
);

drop policy if exists "Admins manage exam dates" on public.exam_dates;
create policy "Admins manage exam dates"
on public.exam_dates for all to authenticated
using ((select private.is_admin()))
with check ((select private.is_admin()));

commit;
