# Technical Documentation — Firbak

Project-wide technical reference for the Firbak Rails app. For *why* we chose each approach, see `Architecture_Decisions.md`. For model APIs, see `Object_And_Function_Definitions.md`. For end-user steps, see `User_Guide.md` / `README.md`.

**App root:** `Firbak/` (Rails 8.1)  
**Demo:** https://firbak-csce606-619e9a474ba3.herokuapp.com/

---

## 1. Stack

| Layer | Choice |
|-------|--------|
| Framework | Rails 8.1, server-rendered ERB |
| Assets | Propshaft + one stylesheet (`application.css`) |
| Auth | `has_secure_password` (bcrypt); user id in Rails session cookie |
| Dev/test DB | SQLite |
| Production DB | PostgreSQL (Heroku) |
| Acceptance tests | Cucumber + Capybara (`rack_test`) |
| Unit/controller tests | RSpec |
| Coverage / lint | SimpleCov, RuboCop (Rails Omakase) |
| Deploy | GitHub Actions → `git subtree split` of `Firbak/` → Heroku |

All Rails commands run from `Firbak/`.

---

## 2. Data model

### Users
- `users`: `name`, `email` (unique, stored lowercased), `role` (`instructor` / `ta` / `student`), `password_digest`.
- **Account role** controls app-wide abilities (e.g. manage question sets, create courses).
- Self sign-up always creates a **student**; role is never taken from the form (#62).

### Courses
- `courses`: `name`, `owner_id` (FK users), `code` (unique, 6 chars, A–Z/2–9 excluding I/O/1/0).
- `course_memberships`: `course_id`, `user_id`, `role` (per-course instructor/ta/student).
- `courses_question_sets`: many-to-many link between courses and question sets.
- Deleting a course nullifies `sessions.course_id` so past summaries remain (#67).

### Question sets, questions, choices
- `question_sets`: `title`, `owner_id` (instructor who owns the set).
- `questions`: `number`, `body`, `question_set_id`.
- `choices`: `body`, `correct`, `feedback` (pre-programmed text for that wrong/right choice), `question_id`.
- Dependent destroy: set → questions → choices; set → sessions.

### Sessions and participants
- `sessions`: `question_set_id`, `host_id`, `course_id` (optional), `code` (unique 4-digit), `status` (`active` / `ended`), `summary` (JSON).
- `session_participants`: join table (`session_id`, `user_id`).

### Responses and live feedback
- `responses`: `session_id`, `user_id`, `question_id`, `choice_id`, `correct` (copied from choice on save).
- `feedbacks`: live staff messages (`session_id`, `from_user_id`, `to_user_id`, `question_id`, `content`, `delivered`).

Foreign keys and cleanup: migration `CleanUpReferences` (#67).

---

## 3. Authentication and roles

| Flow | Routes | Controller |
|------|--------|------------|
| Login | `GET/POST /login` | `LoginsController` |
| Logout | `POST /logout` | `LoginsController#destroy` — also **ends** any active sessions this user hosts |
| Sign up | `GET/POST /signup` | `RegistrationsController` — student only |

`ApplicationController` provides `current_user`, `logged_in?`, `require_login`, and role helpers (`can_manage_sets?`, `can_give_live_feedback?`, etc.).

Login and sign-up call `reset_session` before storing `user_id` (session fixation).

**Course roles (#64):** instructors change membership roles from the course roster (`PATCH /courses/:id/members/:user_id`).

---

## 4. Courses (#22, #63)

| Action | Route |
|--------|-------|
| List / create / join | `GET /courses`, `GET /courses/new`, `POST /courses`, `POST /courses/join` |
| Change member role | `PATCH /courses/:id/members/:user_id` |

- `Course.create_for(owner, attrs)` creates the course and adds the owner as an instructor member.
- Join uses the 6-character course code; new members get a course role based on rules in the model/controller.

---

## 5. Question sets and questions (#25, #65, #66, #88)

| Action | Route |
|--------|-------|
| CRUD sets | `resources :question_sets` (+ nested questions) |
| Create / edit question | nested under set; top-level `resources :questions` for edit/update/destroy |
| Start session | `POST /question_sets/:id/launch_session` |

**Launch rules (#26):** owner only; set must have ≥1 question; instructor must pick a **course** that includes this set; then `Session.start(...)`.

Instructors can only attach/detach courses they teach when editing a set (`question_set_params`).

---

## 6. Live sessions

### Host (#26, #27)
1. `Session.start` creates `active` session + unique 4-digit `code`.
2. Host lands on `GET /sessions/:id` — join code, student table (question / struggling / Send Feedback), **End session**.

### Join (#29, #31)
| Route | Purpose |
|-------|---------|
| `GET /sessions/join` | Join form |
| `POST /sessions/join` | Submit code |

`SessionsController#join`:
- Unknown code → **Invalid session code** (same message for blank/unknown).
- Ended → **Session has ended**.
- Not a course member → **You must be in this session's course to join it**.
- Else `Session#join` → participant + redirect **Joined session**.

### Progress during class (#50, #33)
- `Session#current_question_for(student)` = first question (by number) not yet answered **correctly**.
- `POST /sessions/:id/responses` answers that question only (question id not from the form).
- Wrong answer → stay on question + show choice `feedback` (#28); can resubmit (#33 / #60).
- Host/TA view uses **Refresh** (no WebSockets — Architecture Decision 10).

### End session (#10)
| Route | Purpose |
|-------|---------|
| `POST /sessions/:id/end` | Host ends session |
| `POST /sessions/:id/leave` | Non-host leaves; host leave also ends |

- Non-host end attempt → **You are not authorized to do that**.
- `Session#end` → `status: ended` + write summary JSON → host redirected to summary (**Session ended**).
- Students then see **Session has ended** and no Submit button.

Acceptance: `Firbak/features/end_session.feature`.

### Leave vs end
- Host leave ends the session (same as end, then back to question sets).
- Student/TA leave returns to join without ending the room.

---

## 7. Feedback

### Pre-programmed (#28)
- Stored on `choices.feedback`.
- Shown to the student when their submitted choice is wrong (`Response#feedback`).

### Live mid-session (#7, #34, #58, #59)
| Route | Purpose |
|-------|---------|
| `GET /sessions/:session_id/feedback` | Form (staff → one student) |
| `POST /sessions/:session_id/feedback` | Send (`FeedbacksController#send_feedback`) |

Sender must be able to give live feedback (account or course role); recipient must be a participant; blocked after session ended. Student sees it on their session page after refresh.

---

## 8. Summary and history

### End-of-session summary (#32)
- `GET /sessions/:id/summary` — **host only**, only when ended.
- Snapshot in `sessions.summary` from `build_summary`:
  - first attempt per student/question only;
  - per-question correct/missed and per-choice counts;
  - `most_missed` ranking;
  - `answered`, `participant_count`.

### Past sessions (#78)
- `GET /history` — instructor’s ended sessions grouped by owned question set.
- Shows date, code, participants, answers, accuracy, most-missed, link to full summary.
- Accuracy trend when a set has ≥2 answered runs.
- Active sessions omitted.
- Helpers: `summary_answered_count`, `summary_participant_count`, `summary_correct_count`, `summary_accuracy_percentage`, `summary_most_missed_question`.

---

## 9. Front end (#61, #77)

- Single stylesheet: `Firbak/app/assets/stylesheets/application.css`.
- Design tokens (CSS variables), light/dark theme, shared classes: `page`, `panel`, `pill`, `btn-*`, `session-card`, tables, empty states.
- No JS framework; theme toggle is the main client script.
- Works without JavaScript for core flows (forms + full page loads).

---

## 10. Testing and quality

| Kind | Location / tool |
|------|-----------------|
| Acceptance | `Firbak/features/*.feature` + `features/step_definitions/` |
| Model / controller | `Firbak/spec/` |
| DB cleaning for Cucumber | `DatabaseCleaner` in `features/support/` |
| Coverage | SimpleCov (RSpec + Cucumber merged) |
| Style | RuboCop |

BDD flow: story → Cucumber feature → implementation → RSpec.

---

## 11. Deployment
### From Fresh Clone:
- Install Ruby 3.4.10, then run bundle install.
- Run bin/rails db:prepare db:seed.
- Run the tests: bundle exec rspec, bundle exec cucumber and bundle exec rubocop.
- run these lines in the root directory:
    - `heroku create firbak-csce606`
    - `heroku addons:create heroku-postgresql:essential-0 -a firbak-csce606`
    - `heroku config:set SECRET_KEY_BASE=$(cd Firbak && bin/rails secret) -a firbak-csce606`
- Add the HEROKU_API_KEY (from `heroku authorizations:create`, explained more in deploy.yml) and HEROKU_APP_NAME (firbak-csce606) GitHub secrets.
- Push to main, and seed production if you want the demo accounts using this line:
    - `heroku run bin/rails db:seed -a firbak-csce606`

### If Pushing to Source Code (or Once Above is Set Up):
- Push/merge to `main` → `.github/workflows/deploy.yml`.
- Splits `Firbak/` and pushes to Heroku (`HEROKU_API_KEY`, `HEROKU_APP_NAME`).
- `Procfile` `release: bin/rails db:migrate` runs migrations before the new release takes traffic.

---

## 12. Key files map

| Area | Path |
|------|------|
| Routes | `Firbak/config/routes.rb` |
| Session model | `Firbak/app/models/session.rb` |
| User / Course / QuestionSet / … | `Firbak/app/models/` |
| Live session / join / end | `Firbak/app/controllers/sessions_controller.rb` |
| Start session / history | `Firbak/app/controllers/question_sets_controller.rb` |
| Answers | `Firbak/app/controllers/responses_controller.rb` |
| Live feedback | `Firbak/app/controllers/feedbacks_controller.rb` |
| Auth | `Firbak/app/controllers/logins_controller.rb`, `registrations_controller.rb` |
| Courses | `Firbak/app/controllers/courses_controller.rb` |
| Views | `Firbak/app/views/` |
| Schema | `Firbak/db/schema.rb` |

---

## 13. Related issue / PR anchors (session stack)

| Topic | Issues / PRs (examples) |
|-------|-------------------------|
| Session model | #27 |
| Host session | #26 |
| Join + clear errors | #29, #31 |
| End session acceptance | #10 |
| Summary / first attempts | #32 |
| Past session history | #78 / PR #87 |
| Shared styling | #61 / PR #77 |
| DB reference cleanup | #67 |
| Registration | #62 |
| Courses view / roles | #63, #64 |
