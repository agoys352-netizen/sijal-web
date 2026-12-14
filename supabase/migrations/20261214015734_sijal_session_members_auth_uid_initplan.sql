-- Optimize auth.uid() evaluation for session membership policies.
-- Preserve the existing authorization predicates; only cache the stable identity lookup.

DROP POLICY IF EXISTS members_insert ON public.session_members;
CREATE POLICY members_insert
ON public.session_members
FOR INSERT
TO authenticated
WITH CHECK (
  user_id = (SELECT auth.uid())
  AND (
    role = 'MEMBER'
    OR (
      role = 'LEADER'
      AND EXISTS (
        SELECT 1
        FROM public.survey_sessions s
        WHERE s.id = session_members.session_id
          AND s.creator_id = (SELECT auth.uid())
      )
    )
  )
);

DROP POLICY IF EXISTS members_select ON public.session_members;
CREATE POLICY members_select
ON public.session_members
FOR SELECT
TO authenticated
USING (
  user_id = (SELECT auth.uid())
  OR public.is_session_member(session_id)
);
