-- SLD Jump: start a new solo season (Top 10 reset).
-- Keeps every account, password, duel result, duel points, medals, streaks and play time.
-- Before clearing, all solo scores are copied into an archive table (scores_archive_2026_12),
-- so nothing is truly lost.

create table if not exists public.scores_archive_2026_12 as select * from public.scores;
alter table public.scores_archive_2026_12 enable row level security;
revoke all on public.scores_archive_2026_12 from anon, authenticated;

delete from public.scores;                        -- clears the solo Top 10 (all maps, Messe, Lager)
delete from public.runs;                          -- old anti-cheat run tickets
delete from public.news where kind = 'record';    -- old "new solo record" news
insert into public.news (kind, a) values ('season', 'SLD');
