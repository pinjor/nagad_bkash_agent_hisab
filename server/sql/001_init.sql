create table if not exists shops (
  id uuid primary key,
  name text not null,
  created_at timestamptz not null default now()
);

create table if not exists users (
  id uuid primary key,
  shop_id uuid not null references shops(id),
  name text not null,
  phone text not null default '',
  role text not null check (role in ('admin', 'employee')),
  pin_hash text not null,
  pin_salt text not null,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (shop_id, name)
);

alter table users add column if not exists pin_note text not null default '';
-- ভাষা on the account (ADR-0026): null until the person chooses; the client then uses the phone's digits.
alter table users add column if not exists lang text check (lang in ('bn', 'bn-en', 'en'));

create table if not exists sessions (
  token text primary key,
  user_id uuid not null references users(id),
  shop_id uuid not null references shops(id),
  expires_at timestamptz not null
);

create table if not exists pockets (
  shop_id uuid not null references shops(id),
  id text not null,
  name_bn text not null,
  sort int not null,
  primary key (shop_id, id)
);

create table if not exists people (
  id uuid primary key,
  shop_id uuid not null references shops(id),
  name text not null,
  phone text not null default '',
  created_at timestamptz not null,
  created_by uuid references users(id)
);

create table if not exists transactions (
  id uuid primary key,
  shop_id uuid not null references shops(id),
  txn_type text not null,
  amount_paisa bigint not null,
  date date not null,
  status text not null check (status in ('active', 'void')),
  device_id text not null,
  created_by uuid references users(id),
  created_at timestamptz not null,
  void_reason text,
  voided_at timestamptz
);

create table if not exists txn_legs (
  id uuid primary key,
  shop_id uuid not null references shops(id),
  txn_id uuid not null references transactions(id),
  pocket_id text not null,
  amount_paisa bigint not null
);

create table if not exists loans (
  id uuid primary key,
  shop_id uuid not null references shops(id),
  person_id uuid not null references people(id),
  direction text not null check (direction in ('lend', 'borrow')),
  principal_paisa bigint not null,
  pocket_id text not null,
  opened_at timestamptz not null,
  due_at timestamptz,
  closed_at timestamptz,
  status text not null check (status in ('open', 'partial', 'closed')),
  created_by uuid references users(id)
);

create table if not exists loan_events (
  id uuid primary key,
  shop_id uuid not null references shops(id),
  loan_id uuid not null references loans(id),
  type text not null check (type in ('open', 'repayment')),
  amount_paisa bigint not null,
  at timestamptz not null,
  actor_id uuid references users(id),
  note text not null default ''
);

alter table users add column if not exists phone text not null default '';
create unique index if not exists users_shop_phone on users (shop_id, phone) where phone <> '';
alter table transactions add column if not exists phone text not null default '';
alter table transactions add column if not exists party text not null default '';
insert into pockets (shop_id, id, name_bn, sort)
select s.id, 'PHARMA', 'ফার্মেসি', 5 from shops s
on conflict do nothing;
insert into pockets (shop_id, id, name_bn, sort)
select s.id, 'MOBILE', 'মোবাইল', 6 from shops s
on conflict do nothing;
create index if not exists transactions_shop_date on transactions (shop_id, date);
create index if not exists loans_shop_status on loans (shop_id, status);

-- তথ্য: customer details saved with an entry (BR-36, ADR-0013).
create table if not exists txn_info (
  txn_id uuid primary key references transactions(id),
  shop_id uuid not null references shops(id),
  phone text not null,
  name text not null,
  address text not null default '',
  remarks text not null default '',
  created_at timestamptz not null,
  created_by uuid references users(id)
);
create index if not exists txn_info_shop_phone on txn_info (shop_id, phone);
create index if not exists txn_info_shop_created on txn_info (shop_id, created_at);

-- তথ্য photos (NID, photo, birth certificate), keyed by the customer's phone in the shop.
create table if not exists customer_photos (
  id uuid primary key,
  shop_id uuid not null references shops(id),
  phone text not null,
  kind text not null check (kind in ('nid', 'photo', 'birth', 'other')),
  content_type text not null,
  size_bytes int not null,
  data bytea not null,
  created_at timestamptz not null,
  created_by uuid references users(id),
  deleted_at timestamptz,
  deleted_by uuid references users(id)
);
create index if not exists customer_photos_shop_phone on customer_photos (shop_id, phone);

-- Owner edit and বাতিল (ADR-0017). Nothing is ever erased: বাতিল rows stay, edits keep their old values in ledger_edits.
alter table transactions add column if not exists loan_id uuid;
alter table transactions add column if not exists loan_event_id uuid;
alter table transactions add column if not exists voided_by uuid references users(id);
alter table transactions add column if not exists edited_at timestamptz;
alter table transactions add column if not exists edited_by uuid references users(id);
alter table loans add column if not exists voided_at timestamptz;
alter table loans add column if not exists voided_by uuid references users(id);
alter table loans add column if not exists void_reason text;
alter table loans add column if not exists edited_at timestamptz;
alter table loans add column if not exists edited_by uuid references users(id);
alter table loan_events add column if not exists voided_at timestamptz;
alter table loan_events add column if not exists voided_by uuid references users(id);
alter table people add column if not exists deleted_at timestamptz;
alter table people add column if not exists deleted_by uuid references users(id);
alter table people add column if not exists edited_at timestamptz;
alter table people add column if not exists edited_by uuid references users(id);
alter table txn_info add column if not exists edited_at timestamptz;
alter table txn_info add column if not exists edited_by uuid references users(id);
create table if not exists ledger_edits (
  id uuid primary key,
  shop_id uuid not null references shops(id),
  entity text not null check (entity in ('transaction', 'loan', 'loan_event', 'person', 'txn_info', 'opening')),
  entity_id uuid not null,
  action text not null check (action in ('edit', 'void')),
  before jsonb not null default '{}'::jsonb,
  after jsonb not null default '{}'::jsonb,
  actor_id uuid references users(id),
  at timestamptz not null default now()
);
create index if not exists ledger_edits_entity on ledger_edits (shop_id, entity, entity_id);
-- One money entry per loan and per repayment (I2, I3).
create unique index if not exists transactions_one_per_loan on transactions (loan_id) where loan_id is not null;
create unique index if not exists transactions_one_per_event on transactions (loan_event_id) where loan_event_id is not null;
-- Link older money entries to their loan or repayment by the exact clock reading both were written with.
-- Only pairs with exactly one candidate on each side are linked; the rest stay unlinked (ADR-0017, `unlinked`).
with pairs as (
  select t.id as txn_id, l.id as loan_id,
    count(*) over (partition by t.id) as per_txn,
    count(*) over (partition by l.id) as per_loan
  from transactions t
  join loans l on l.shop_id = t.shop_id and l.opened_at = t.created_at and l.principal_paisa = t.amount_paisa
    and t.txn_type = case l.direction when 'lend' then 'LEND' else 'BORROW' end
  where t.loan_id is null and t.txn_type in ('LEND', 'BORROW')
    and not exists (select 1 from transactions x where x.loan_id = l.id)
)
update transactions t set loan_id = p.loan_id from pairs p where t.id = p.txn_id and p.per_txn = 1 and p.per_loan = 1;
with pairs as (
  select t.id as txn_id, e.id as event_id,
    count(*) over (partition by t.id) as per_txn,
    count(*) over (partition by e.id) as per_event
  from transactions t
  join loan_events e on e.shop_id = t.shop_id and e.type = 'repayment' and e.at = t.created_at and e.amount_paisa = t.amount_paisa
  join loans l on l.id = e.loan_id and t.txn_type = case l.direction when 'lend' then 'REPAY_IN' else 'REPAY_OUT' end
  where t.loan_event_id is null and t.txn_type in ('REPAY_IN', 'REPAY_OUT')
    and not exists (select 1 from transactions x where x.loan_event_id = e.id)
)
update transactions t set loan_event_id = p.event_id from pairs p where t.id = p.txn_id and p.per_txn = 1 and p.per_event = 1;

-- When the owner last downloaded the backup file (ADR-0020).
alter table shops add column if not exists last_export_at timestamptz;

-- The shop's owner among its admins (ADR-0022). Only the owner makes or removes admins and changes another admin.
-- Backfilled once with each shop's earliest admin.
alter table shops add column if not exists owner_id uuid references users(id);
update shops s set owner_id = (
  select u.id from users u where u.shop_id = s.id and u.role = 'admin' order by u.created_at, u.id limit 1
) where s.owner_id is null;

-- The testing-only reset (ADR-0024). data_epoch counts resets; phones send it with /api/sync so rows written before a
-- reset are refused. data_reset_at lets the server drop such rows from builds that do not send the epoch.
alter table shops add column if not exists data_epoch int not null default 0;
alter table shops add column if not exists data_reset_at timestamptz;
