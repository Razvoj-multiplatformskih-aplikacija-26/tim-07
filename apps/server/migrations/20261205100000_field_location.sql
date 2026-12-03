-- migrate:up
ALTER TABLE sports_fields
  ADD COLUMN latitude double precision CHECK (latitude BETWEEN -90 AND 90),
  ADD COLUMN longitude double precision CHECK (longitude BETWEEN -180 AND 180),
  ADD CONSTRAINT sports_fields_location_pair CHECK ((latitude IS NULL) = (longitude IS NULL));

-- migrate:down
ALTER TABLE sports_fields
  DROP CONSTRAINT sports_fields_location_pair,
  DROP COLUMN longitude,
  DROP COLUMN latitude;
