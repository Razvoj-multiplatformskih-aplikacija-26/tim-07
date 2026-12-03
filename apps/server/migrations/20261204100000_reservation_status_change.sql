-- migrate:up
ALTER TABLE reservations
  ADD COLUMN status_changed_by integer REFERENCES users (id),
  ADD COLUMN status_changed_at timestamptz;

-- migrate:down
ALTER TABLE reservations
  DROP COLUMN status_changed_by,
  DROP COLUMN status_changed_at;
