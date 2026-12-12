-- MVP 5 fix: do not notify the payer about their own confirmation when the
-- confirmer is the payer (organizer/recipient overlap).

create or replace function private.notify_contribution_transition()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_organizer_id uuid;
  v_recipient_id uuid;
  v_target_id uuid;
begin
  select g.organizer_id into v_organizer_id
  from public.gamiyas as g where g.id = new.gamiya_id;
  select r.recipient_id into v_recipient_id
  from public.rounds as r where r.id = new.round_id;

  if new.status = 'claimed' and old.status <> 'claimed' then
    foreach v_target_id in array array[v_organizer_id, v_recipient_id] loop
      if v_target_id is not null and v_target_id <> new.user_id then
        perform private.enqueue_notification(
          v_target_id,
          'payment_claimed',
          new.gamiya_id,
          'payment_claimed:' || new.id::text || ':' || coalesce(new.claimed_at::text, ''),
          pg_catalog.jsonb_build_object(
            'round_id', new.round_id,
            'contribution_id', new.id
          )
        );
      end if;
    end loop;
  elsif new.status = 'confirmed' and old.status <> 'confirmed' then
    if new.confirmed_by is distinct from new.user_id then
      perform private.enqueue_notification(
        new.user_id,
        'payment_confirmed',
        new.gamiya_id,
        'payment_confirmed:' || new.id::text,
        pg_catalog.jsonb_build_object(
          'round_id', new.round_id,
          'contribution_id', new.id,
          'confirmed_by', new.confirmed_by
        )
      );
    end if;
  elsif new.status = 'pending' and old.status = 'claimed'
        and new.rejected_at is not null then
    perform private.enqueue_notification(
      new.user_id,
      'payment_rejected',
      new.gamiya_id,
      'payment_rejected:' || new.id::text || ':' || new.rejected_at::text,
      pg_catalog.jsonb_build_object(
        'round_id', new.round_id,
        'contribution_id', new.id,
        'reason', new.reject_reason
      )
    );
  end if;
  return new;
end;
$$;

revoke all on function private.notify_contribution_transition() from public, anon, authenticated, service_role;
