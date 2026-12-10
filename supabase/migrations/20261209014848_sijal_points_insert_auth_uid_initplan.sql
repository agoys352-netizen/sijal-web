-- Preserve existing surveyor/session authorization checks while evaluating
-- the request identity once per statement (Supabase RLS init-plan optimization).
DROP POLICY IF EXISTS points_insert ON public.survey_points;

CREATE POLICY points_insert
ON public.survey_points
FOR INSERT
TO authenticated
WITH CHECK (
  surveyor_id = (SELECT auth.uid())
  AND is_session_member(session_id)
  AND is_session_unlocked(session_id)
);
