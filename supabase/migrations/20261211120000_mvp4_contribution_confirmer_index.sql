-- MVP 4 follow-up: index the contributions.confirmed_by foreign key
-- (performance advisor: unindexed foreign keys).

create index contributions_confirmed_by_idx
  on public.contributions (confirmed_by);
