-- Cache auth.uid() once per statement for the remaining survey point/session policies.
-- Predicates and role scope are intentionally unchanged; only auth.uid() evaluation is wrapped.
BEGIN;

DROP POLICY IF EXISTS points_delete ON public.survey_points;
CREATE POLICY points_delete
  ON public.survey_points
  FOR DELETE
  TO authenticated
  USING (
    is_session_unlocked(session_id)
    AND (
      surveyor_id = (SELECT auth.uid())
      OR is_session_leader(session_id)
    )
  );

DROP POLICY IF EXISTS points_update ON public.survey_points;
CREATE POLICY points_update
  ON public.survey_points
  FOR UPDATE
  TO authenticated
  USING (
    is_session_unlocked(session_id)
    AND (
      surveyor_id = (SELECT auth.uid())
      OR is_session_leader(session_id)
    )
  );

DROP POLICY IF EXISTS sessions_delete ON public.survey_sessions;
CREATE POLICY sessions_delete
  ON public.survey_sessions
  FOR DELETE
  TO authenticated
  USING (creator_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS sessions_insert ON public.survey_sessions;
CREATE POLICY sessions_insert
  ON public.survey_sessions
  FOR INSERT
  TO authenticated
  WITH CHECK (creator_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS sessions_update ON public.survey_sessions;
CREATE POLICY sessions_update
  ON public.survey_sessions
  FOR UPDATE
  TO authenticated
  USING (creator_id = (SELECT auth.uid()));

COMMIT;
