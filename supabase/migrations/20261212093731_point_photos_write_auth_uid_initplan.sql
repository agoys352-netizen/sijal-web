-- Preserve point photo ownership, session membership, leader override, and lock checks.
-- Evaluate the authenticated user id once per statement for RLS performance.
DROP POLICY IF EXISTS photos_write ON public.point_photos;

CREATE POLICY photos_write
ON public.point_photos
FOR ALL
TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM public.survey_points p
    WHERE p.id = point_photos.point_id
      AND public.is_session_unlocked(p.session_id)
      AND (
        p.surveyor_id = (SELECT auth.uid())
        OR public.is_session_leader(p.session_id)
      )
  )
)
WITH CHECK (
  EXISTS (
    SELECT 1
    FROM public.survey_points p
    WHERE p.id = point_photos.point_id
      AND public.is_session_unlocked(p.session_id)
      AND (
        p.surveyor_id = (SELECT auth.uid())
        OR public.is_session_leader(p.session_id)
      )
  )
);
