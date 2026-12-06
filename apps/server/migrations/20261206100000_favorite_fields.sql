-- migrate:up
CREATE TABLE favorite_fields (
  user_id integer NOT NULL REFERENCES users (id) ON DELETE CASCADE,
  field_id integer NOT NULL REFERENCES sports_fields (id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, field_id)
);

CREATE INDEX favorite_fields_by_field ON favorite_fields (field_id);

-- migrate:down
DROP TABLE favorite_fields;
