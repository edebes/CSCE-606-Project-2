# Technical Documentation — Firbak

Short reference for how the live-session stack is modeled and wired. Deeper “why” decisions live in `Architecture_Decisions.md`. Object APIs are summarized in `Object_And_Function_Definitions.md`.

---

### Data Model

#### Courses
- `courses.owner_id` (FK users, required) and `courses.code` (unique, 6 chars, A–Z/2–9).
- `sessions.course_id` (FK courses, optional; set to null if the course is deleted).
- Routes: `GET /courses`, `GET /courses/new`, `POST /courses`, `POST /courses/join`.

#### Sessions (#26, #27)
- `sessions.question_set_id` (FK question_sets, required) — which set is being run.
- `sessions.host_id` (FK users, required) — instructor who started the session.
- `sessions.code` (unique string, 4 digits) — spoken join code for the room.
- `sessions.status` — `active` or `ended` (default `active`).
- `sessions.summary` — JSON snapshot written when the session ends (see Summary below).
- `session_participants` — join table (`session_id`, `user_id`, unique pair) for who has joined.

#### Responses
- `responses` ties `session_id`, `user_id`, `question_id`, `choice_id`, and a denormalized `correct` flag.
- Multiple rows per student/question are allowed (resubmits); summaries use each student’s **first** attempt only (#32).

---

### Host a session (#26)

1. Instructor opens **Question sets** and chooses a course + **Start session**.
2. `QuestionSetsController#launch_session` checks ownership, non-empty set, and that the set belongs to a course the instructor teaches.
3. `Session.start(...)` creates an `active` row with a fresh unique 4-digit `code` and empty `summary`.
4. Host is redirected to `GET /sessions/:id` (host view: join code, participants, End session).

Route: `POST /question_sets/:id/launch_session`

---

### Join a session (#29, #31)

1. Student/TA opens `GET /sessions/join` and posts a code to `POST /sessions/join`.
2. `SessionsController#join`:
   - Unknown / blank code → re-render join page with **Invalid session code** (#31).
   - Ended session → **Session has ended**.
   - User not in the session’s course → **You must be in this session's course to join it**.
   - Otherwise `Session#join` adds them to `session_participants` and redirects to the live session (**Joined session**).
3. Invalid codes share one message so the UI does not reveal whether a code exists.

Routes: `GET /sessions/join`, `POST /sessions/join`

---

### End a session (#10)

1. Only the **host** sees **End session** on the live page (`button_to` → `POST /sessions/:id/end`).
2. `SessionsController#end_session`:
   - Non-host (student/TA/other instructor) → redirect with **You are not authorized to do that**; status stays `active`.
   - Already ended → redirect to summary with **Session has already ended**.
   - Active host end → `Session#end` sets `status` to `ended`, writes the summary JSON, redirects to summary with **Session ended**.
3. After end, students on `GET /sessions/:id` see **Session has ended** and no Submit control (acceptance #10).
4. Host logout also ends any active sessions they host (`LoginsController#destroy`), so the room is not left open without a host.

Route: `POST /sessions/:id/end` → `SessionsController#end_session`

Acceptance coverage: `Firbak/features/end_session.feature` (+ `end_session_steps.rb`).

---

### Session summary snapshot (#32) and history (#78)

When `Session#end` runs, `build_summary` stores JSON on `sessions.summary`:

- Counts each student’s **first** attempt per question.
- Per-question correct/missed and per-choice pick counts.
- `most_missed` ranked for the instructor summary page.
- Top-level `answered` and `participant_count`.

`GET /sessions/:id/summary` — host only, and only after the session has ended.

`GET /history` (`QuestionSetsController#history`) — instructor’s ended sessions **grouped by question set**, with accuracy trend (first → latest) when a set has multiple answered runs. Active sessions are omitted. Each row links to the full summary.

Helpers on `Session`: `summary_answered_count`, `summary_participant_count`, `summary_correct_count`, `summary_accuracy_percentage`, `summary_most_missed_question`.

---

### Key classes / files

| Area | Location |
|------|----------|
| Session model | `Firbak/app/models/session.rb` |
| Live session + join + end | `Firbak/app/controllers/sessions_controller.rb` |
| Start session | `Firbak/app/controllers/question_sets_controller.rb` (`#launch_session`) |
| Past summaries | `Firbak/app/controllers/question_sets_controller.rb` (`#history`) |
| Host / student UI | `Firbak/app/views/sessions/show.html.erb` |
| Join UI | `Firbak/app/views/sessions/new_join.html.erb` |
| History UI | `Firbak/app/views/question_sets/history.html.erb` |
| Routes | `Firbak/config/routes.rb` |

---

### Layout / styling (#61)

Shared Firbak chrome (panels, pills, forms, session card, dark mode tokens) lives in `Firbak/app/assets/stylesheets/application.css`. Session/join/summary/history pages use those shared classes; styling is CSS-only (no controller logic).
