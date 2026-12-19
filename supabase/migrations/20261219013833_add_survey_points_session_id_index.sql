-- Support session-scoped point queries and ON DELETE CASCADE checks.
-- Keep this index limited to the existing session_id foreign key.
CREATE INDEX IF NOT EXISTS survey_points_session_id_idx
  ON public.survey_points (session_id);
