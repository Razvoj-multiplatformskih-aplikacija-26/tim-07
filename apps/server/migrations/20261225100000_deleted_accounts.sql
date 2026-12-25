-- migrate:up
ALTER TABLE users
  ADD COLUMN deleted_at timestamptz,
  ALTER COLUMN first_name DROP NOT NULL,
  ALTER COLUMN last_name DROP NOT NULL,
  ALTER COLUMN email DROP NOT NULL,
  ALTER COLUMN phone_number DROP NOT NULL,
  ALTER COLUMN date_of_birth DROP NOT NULL,
  ALTER COLUMN password_hash DROP NOT NULL;

ALTER TABLE users ADD CONSTRAINT users_deleted_without_personal_data CHECK (
  CASE WHEN deleted_at IS NULL
    THEN num_nulls(first_name, last_name, email, phone_number, date_of_birth, password_hash) = 0
    ELSE num_nonnulls(first_name, last_name, email, phone_number, date_of_birth, password_hash) = 0
  END
);

-- migrate:down
ALTER TABLE users DROP CONSTRAINT users_deleted_without_personal_data;

UPDATE users SET first_name = '', last_name = '', email = 'obrisan-' || id, phone_number = '',
  date_of_birth = '1900-01-01', password_hash = '', is_active = false
WHERE deleted_at IS NOT NULL;

ALTER TABLE users
  DROP COLUMN deleted_at,
  ALTER COLUMN first_name SET NOT NULL,
  ALTER COLUMN last_name SET NOT NULL,
  ALTER COLUMN email SET NOT NULL,
  ALTER COLUMN phone_number SET NOT NULL,
  ALTER COLUMN date_of_birth SET NOT NULL,
  ALTER COLUMN password_hash SET NOT NULL;
