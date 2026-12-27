-- Support lookups and foreign-key checks by authenticated user.
-- The existing (session_id, user_id) unique index does not cover user_id alone.
CREATE INDEX IF NOT EXISTS surveyor_locations_user_id_idx
  ON public.surveyor_locations (user_id);
