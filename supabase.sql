-- ArchitecHH Liedtext-Spiel: Datenbank-Setup
-- Im Supabase Dashboard unter "SQL Editor" einmal komplett ausführen.
-- Voraussetzung: Authentication > Sign In / Providers > "Allow anonymous sign-ins" aktivieren.

-- 1) Tabellen ---------------------------------------------------------------
create table if not exists public.lied_questions (
  id       int primary key,
  position int not null unique,
  text     text not null
);

create table if not exists public.lied_assignments (
  user_id     uuid primary key references auth.users(id) on delete cascade,
  question_id int not null references public.lied_questions(id),
  nickname    text,
  answer      text,
  created_at  timestamptz not null default now(),
  answered_at timestamptz
);

create table if not exists public.lied_admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);

-- 2) Fragen -----------------------------------------------------------------
insert into public.lied_questions (id, position, text) values
 (1, 1, 'Fang an wie ein Märchen: „Es war einmal …“ – wer oder was war einmal bei ArchitecHH?'),
 (2, 2, 'Nenne ein Verb, das dieses Jahr in Meetings am häufigsten gefallen ist, und bau es in deinen Satz ein.'),
 (3, 3, 'Denk an deinen ersten Tag bei ArchitecHH. Welches Bild hattest du damals im Kopf?'),
 (4, 4, 'Wenn unser Team eine Märchenfigur wäre …'),
 (5, 5, '„Spieglein, Spieglein an der Wand …“: Welches Tool oder Dokument ist bei uns der Zauberspiegel, der alles zeigt?'),
 (6, 6, 'Beschreib deine tägliche Aufgabe bei ArchitecHH so, dass deine Oma sie versteht.'),
 (7, 7, 'Was passiert bei uns garantiert jede Woche zur selben Zeit?'),
 (8, 8, 'Ergänze den Satz: „Im Januar dachten wir noch …, heute wissen wir …“'),
 (9, 9, 'Architekt:innen bauen Häuser, wir bauen … was? Vervollständige den Satz.'),
 (10, 10, 'Was war die größte Herausforderung 2026?'),
 (11, 11, 'Welcher Moment hat dich dieses Jahr im Team zum Lachen gebracht?'),
 (12, 12, 'Welches Geräusch gehört zu unserem Arbeitstag?'),
 (13, 13, 'Wenn ArchitecHH ein Hamburger Bauwerk wäre: Welches und warum?'),
 (14, 14, 'Welche Superkraft hat unser Team?'),
 (15, 15, 'Welcher Erfolg aus 2026 hat dich stolz gemacht?'),
 (16, 16, 'Wunschzettel: Was wünscht sich das Team vom Weihnachtsmann für 2027?'),
 (17, 17, 'Wenn unser Team einen Stand auf dem Weihnachtsmarkt hätte: Was würden wir verkaufen?'),
 (18, 18, 'Die Rentiere ziehen den Schlitten. Wer oder was zieht bei uns, wenn es eng wird?'),
 (19, 19, 'Was würde dem Grinch an unserer Arbeit überhaupt nicht gefallen?'),
 (20, 20, 'Der Countdown läuft: Was muss bis zu den Feiertagen unbedingt noch fertig werden?'),
 (21, 21, 'Ein besonderes Dankeschön: An wen oder was im Team geht dein Satz?'),
 (22, 22, 'Wenn unser Jahr ein Songtitel wäre, wie würde er heißen?'),
 (23, 23, 'Ein Blick nach vorn: Wie sieht ArchitecHH im Dezember 2027 aus?'),
 (24, 24, 'ArchitecHH-Refrain-Zeile: kurz, mit Reim und so, dass alle mitsingen können.'),
 (25, 25, 'Schließ wie im Märchen ab: „Und wenn sie nicht gestorben sind, dann …“')
on conflict (id) do update set position = excluded.position, text = excluded.text;

-- 3) Rechte (Row Level Security) -------------------------------------------
alter table public.lied_questions   enable row level security;
alter table public.lied_assignments enable row level security;
alter table public.lied_admins      enable row level security;

create or replace function public.lied_is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.lied_admins where user_id = auth.uid());
$$;

-- Teilnehmende haben KEINEN direkten Tabellenzugriff, nur über die Funktionen unten.
-- Nur Moderation darf lesen:
drop policy if exists "admin read lied_questions"   on public.lied_questions;
drop policy if exists "admin read lied_assignments" on public.lied_assignments;
drop policy if exists "admin delete lied_assignments" on public.lied_assignments;
drop policy if exists "admin read lied_admins"      on public.lied_admins;

create policy "admin read lied_questions"     on public.lied_questions   for select using (public.lied_is_admin());
create policy "admin read lied_assignments"   on public.lied_assignments for select using (public.lied_is_admin());
create policy "admin delete lied_assignments" on public.lied_assignments for delete using (public.lied_is_admin());
create policy "admin read lied_admins"        on public.lied_admins      for select using (user_id = auth.uid());

-- 4) Funktionen für Teilnehmende ---------------------------------------------
-- Vergibt beim ersten Aufruf die nächste Frage der Reihe nach (rotierend),
-- bei weiteren Aufrufen die bereits zugewiesene. Gibt nur die EIGENE Zeile zurück.
create or replace function public.lied_claim_question()
returns table (question_id int, question_text text, nickname text, answer text)
language plpgsql security definer set search_path = public as $$
declare
  uid uuid := auth.uid();
  total int;
  taken bigint;
  qid int;
begin
  if uid is null then raise exception 'not authenticated'; end if;

  if not exists (select 1 from lied_assignments a where a.user_id = uid) then
    perform pg_advisory_xact_lock(7316402);          -- verhindert doppelte Vergabe
    select count(*) into total from lied_questions;
    select count(*) into taken from lied_assignments;
    select q.id into qid from lied_questions q
      order by q.position offset (taken % total) limit 1;
    insert into lied_assignments (user_id, question_id) values (uid, qid);
  end if;

  return query
    select q.id, q.text, a.nickname, a.answer
    from lied_assignments a join lied_questions q on q.id = a.question_id
    where a.user_id = uid;
end $$;

create or replace function public.lied_submit_answer(p_answer text, p_nickname text default null)
returns void language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not authenticated'; end if;
  if p_answer is null or length(btrim(p_answer)) < 3 or length(p_answer) > 500 then
    raise exception 'invalid answer';
  end if;
  update lied_assignments
     set answer = btrim(p_answer),
         nickname = nullif(left(btrim(coalesce(p_nickname, '')), 40), ''),
         answered_at = now()
   where user_id = auth.uid();
end $$;

revoke all on function public.lied_claim_question() from public, anon;
revoke all on function public.lied_submit_answer(text, text) from public, anon;
grant execute on function public.lied_claim_question() to authenticated;
grant execute on function public.lied_submit_answer(text, text) to authenticated;
-- (Anonyme Nutzer:innen haben in Supabase die Rolle "authenticated".)

grant execute on function public.lied_is_admin() to authenticated;

-- 5) Moderation: nach dem Anlegen deines Admin-Users (Authentication > Users > Add user,
--    E-Mail + Passwort) hier deine E-Mail eintragen und ausführen:
-- insert into public.lied_admins (user_id)
--   select id from auth.users where email = 'DEINE-EMAIL@example.com';

