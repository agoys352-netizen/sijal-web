-- Support session-scoped reference layer lookups and efficient FK checks.
-- The index is intentionally non-unique; multiple reference layers may belong to one session.
CREATE INDEX IF NOT EXISTS reference_layers_session_id_idx
  ON public.reference_layers (session_id);
