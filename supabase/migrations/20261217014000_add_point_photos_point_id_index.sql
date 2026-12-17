-- Support point-to-photo lookups and efficient ON DELETE CASCADE checks.
-- This index is intentionally limited to the existing point_id foreign key.
CREATE INDEX IF NOT EXISTS point_photos_point_id_idx
  ON public.point_photos (point_id);
