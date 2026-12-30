-- Company Initiatives (applied as migrations founder_os_initiatives, founder_os_initiatives_share_link,
-- founder_os_initiatives_boards and founder_os_initiatives_list_volatile: os_init_list and os__init_who must stay
-- VOLATILE, because they call os__member, which writes last_seen; as STABLE, PostgREST ran them read-only and
-- answered 405, which the boards showed as "Tasks could not be loaded").
-- Tables os_init_tasks (live tasks) and os_shares (the share link's key); RLS on, no policies; reached only
-- through these functions. Granted to anon: os_share_ok, os_init_list, os_init_progress, os_init_save,
-- os_init_delete, os_init_share_link. Not granted (run by the scheduled call import with the owner's rights):
-- os_init_ingest(call_id, kind, tasks jsonb), which adds a call's tasks once.
-- The full definitions live in the migrations; read them with:
--   select pg_get_functiondef(p.oid) from pg_proc p where p.proname like 'os_init%' or p.proname like 'os%share%';

-- founder_os_initiatives_priority_and_remove: priority ('High','Medium','Low') and priority_why on every task (set by the
-- call import's reasoning across all calls; a person's choice is marked 'Set by <name>' and the import leaves it alone),
-- dismissed_at for removing items that are not real to-dos (os_init_dismiss, members and share-link holders, undoable),
-- and os_init_prioritise(board, [{id, priority, why}]) for the import to re-rank a board's open tasks after each call.

-- founder_os_initiatives_wbr_kind: kind 'wbr' (the founders' Weekly Business Review call, Executive board) added to the
-- os_init_tasks kind check and to the kinds os_init_save accepts, beside performance, creative, morning and other.
