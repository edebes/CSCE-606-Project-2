# Architecture Decisions

This document records the main architectural decisions made while building **Firbak**, an in-class feedback app where instructors run live question sessions and students get instant, pre-programmed feedback on wrong answers.

Each decision follows the same short format:
- **Context:** the problem we faced.
- **Decision:** what we chose.
- **Consequences:** what that choice gave us and what it cost.

Issue and PR numbers point to where the work happened in this repository.

| # | Decision | Area |
|---|----------|------|
| 1 | Server-rendered Rails monolith | Application |
| 2 | Rails app in a `Firbak/` subfolder | Repository |
| 3 | SQLite for development and tests, PostgreSQL in production | Data |
| 4 | Built-in authentication instead of Devise | Security |
| 5 | Account roles plus per-course roles; self sign-up is student-only | Security |
| 6 | Domain names: `Course` instead of `Class`, `Session` for a live class session | Domain model |
| 7 | Courses with join codes; sessions belong to a course | Domain model |
| 8 | Students move through questions one at a time, decided by the server | Session flow |
| 9 | Two kinds of feedback: pre-programmed per choice, and live from staff | Feedback |
| 10 | Live updates by page refresh, not WebSockets | Session flow |
| 11 | Session summary stored as a JSON snapshot, counting first attempts | Reporting |
| 12 | The database enforces relationships | Data |
| 13 | BDD with Cucumber and RSpec, plus coverage and linting | Testing |
| 14 | Automatic deploys to Heroku from `main` | Deployment |
| 15 | Plain CSS with a design-token stylesheet | Front end |

---

## 1. Server-rendered Rails monolith

**Context.** The course is built around Rails and SaaS fundamentals. The app needs forms, role-based pages and a database, but not a rich client-side interface.

**Decision.** Build one Rails 8.1 application with ERB views rendered on the server. There is no separate front-end framework and no JSON API between the browser and the server. JavaScript is limited to small touches such as the theme toggle.

**Consequences.**
- One codebase, one deploy and one test stack.
- Cucumber can drive every page with Capybara's `rack_test` driver, which has no JavaScript and makes scenarios fast and reliable.
- Anything "live" has to be handled without client-side updates (see Decision 10).

## 2. Rails app in a `Firbak/` subfolder

**Context.** The repository also holds course deliverables: backlogs, burnup charts, scrum notes and diagrams.

**Decision.** Keep the Rails app in `Firbak/`, with project documents in `docs/` and the user-facing `README.md` at the root.

**Consequences.**
- Documentation and code stay separate, and each is easy to find.
- Heroku expects the app at the root of what it receives, so deploys push only the `Firbak/` folder with `git subtree split` (see Decision 14).
- All Rails commands are run from inside `Firbak/`.

## 3. SQLite for development and tests, PostgreSQL in production

**Context.** Five developers on different machines (Windows with WSL, macOS) needed a database that works with no setup. Heroku does not support SQLite.

**Decision.** Use SQLite in development and test (`sqlite3` only in those groups) and PostgreSQL in production (`pg` only in production).

**Consequences.**
- `bin/rails db:setup` works on any machine with no database server.
- SQL has to stay portable. For example, the #67 migration lowercases emails with standard `LOWER(TRIM(email))`, which both databases support.
- Behaviour that differs between the two (constraint errors, case sensitivity) is handled in the models and at the database level (Decision 12), not left to the database engine.

## 4. Built-in authentication instead of Devise

**Context.** We needed login, logout and student sign-up, and wanted to understand and test every step.

**Decision.** Use Rails' `has_secure_password` (bcrypt) with the user's id stored in the Rails session cookie. `LoginsController` and `RegistrationsController` handle the flow, and `ApplicationController` provides `current_user`, `logged_in?`, `require_login` and role checks.

**Consequences.**
- Little code, no extra gem, and every rule is visible in the app.
- `has_secure_password validations: false` lets seeds and tests create users without passwords. The password rules for sign-up apply only in the `:registration` validation context (#62).
- Both login and sign-up call `reset_session` before storing the user id, so a session id from before login can't be reused (session fixation).
- There is no password reset or email confirmation. Devise would provide these, but they weren't required for this project.

## 5. Account roles plus per-course roles; self sign-up is student-only

**Context.** Instructors, TAs and students see different things. The same person can also have a different role in different courses.

**Decision.**
- Each user has one **account role** (`instructor`, `ta` or `student`). It controls app-wide abilities such as managing question sets and creating courses.
- Each course membership has its own **course role** (`CourseMembership#role`). It controls what a user can do in that course, such as giving live feedback or appearing in `taught_courses`.
- Anyone can sign up, but the account is **always a student**. The role is never read from the form (#62). Instructors promote users from the course roster (#64, PR #86).

**Consequences.**
- No one can make themselves an instructor by editing the sign-up form. A spec checks this.
- Permission checks have to say which role they mean. For example, `can_manage_sets?` uses the account role, while `taught_courses` uses the course role.

## 6. Domain names: `Course` instead of `Class`, `Session` for a live class session

**Context.** The backlog talks about "classes" and "sessions", but `Class` is a core Ruby constant and `session` is already the name of Rails' cookie session.

**Decision.**
- The class model is named **`Course`** (#22).
- A live run of a question set is named **`Session`**, backed by the `sessions` table.
- In controllers, the Rails cookie session is always `session[...]`, and a class session is stored in `@session` or `live_session`.

**Consequences.**
- The model names match the user stories, and there are no clashes with Ruby constants.
- Developers have to read `session` carefully: `session[:user_id]` is the login cookie, while `Session.find(...)` is a class session. The variable naming convention keeps them apart.

## 7. Courses with join codes; sessions belong to a course

**Context.** Instructors need a roster, and a live session should only be open to the students who are actually in that class.

**Decision.**
- A `Course` has an owner, members (`CourseMembership`) and a random **6-character join code**. The code leaves out characters that are easy to confuse: I, O, 1 and 0.
- Question sets are shared with courses through a many-to-many join table, `courses_question_sets`.
- Starting a session requires choosing a course that uses the set, and **only members of that course can join** the session (#83, PR #93).
- Session codes are short **4-digit numbers** that students can type quickly from the board.

**Consequences.**
- One question set can be reused across several courses.
- A student needs two codes: the course code once per semester, and a session code each class.
- Session codes are unique across all sessions in the database, which limits the app to 10,000 sessions in total. Reusing codes once a session has ended would remove that limit.

## 8. Students move through questions one at a time, decided by the server

**Context.** Students should work through the set in order and only move on once they understand each question.

**Decision.** `Session#current_question_for(student)` returns the first question, by number, that the student hasn't answered correctly yet. `ResponsesController` always answers *that* question and never takes a question id from the form. A wrong answer keeps the student on the same question, so they can try again (#33).

**Consequences.**
- Students can't skip ahead or answer out of order by editing the form.
- Every attempt is stored as a `Response`, so the instructor sees which students are stuck (`User#struggling?`), and the summary can tell first attempts from retries (Decision 11).
- Each response copies `correct` from its choice when it is saved, so reports don't have to look the choice up again.

## 9. Two kinds of feedback: pre-programmed per choice, and live from staff

**Context.** The core idea of the app is that a wrong answer gets *specific* feedback straight away. During a session, staff also want to help individual students who are stuck.

**Decision.**
- **Pre-programmed feedback** is a `feedback` text column on each `Choice`, written by the instructor when they build the question. `Response#feedback` returns it for a wrong answer, and nothing for a right one (#28).
- **Live feedback** is a separate `Feedback` model. The host, TAs and course instructors write a message to one student about their current question (#7, #34).

**Consequences.**
- Instant feedback needs no staff action during class, because it is part of the question set.
- Live feedback is stored with its sender, recipient, question and session, so it is deleted along with any of them (Decision 12).

## 10. Live updates by page refresh, not WebSockets

**Context.** Hosts want to see who has joined and who is struggling, and students want to see live feedback. True real-time updates would need Action Cable (WebSockets) plus Redis on Heroku.

**Decision.** Keep every page as a normal request. The host's session page and the student's question page have a **Refresh** button, and everything is recalculated on each page load.

**Consequences.**
- There's no extra infrastructure and no JavaScript, and Cucumber can test the whole flow with `rack_test`.
- Updates appear only after a refresh, not instantly. Automatic polling or Turbo Streams over Action Cable would be the natural next step.

## 11. Session summary stored as a JSON snapshot, counting first attempts

**Context.** When a session ends, the instructor wants to see how the class did and which questions were missed most (#2, #32). Students can retry wrong answers, so counting every attempt would hide what the class got wrong at first.

**Decision.** `Session#end` marks the session as ended and saves `build_summary` into the `sessions.summary` JSON column. The summary counts only each student's **first attempt** per question. For each question it stores the number answered, correct and missed, plus counts per choice, and it ranks the most-missed questions (most misses first, ties broken by question order). The summary page and the past-sessions page (#78, PR #87) both read this snapshot.

**Consequences.**
- A summary never changes after a session ends, even if the question set is later edited.
- The history page is cheap to build: it reads saved JSON instead of re-counting responses.
- Ending a session twice just returns the saved snapshot.
- The snapshot is denormalized: question text is copied in at the moment the session ends.

## 12. The database enforces relationships

**Context.** Early migrations left gaps: a duplicate `users.user_id` column, missing foreign keys, nullable required fields, and no unique email index. Deleting records sometimes failed or left orphaned rows behind.

**Decision.** Migration `CleanUpReferences` (#67, PR #72) does the following:
- removes `users.user_id`;
- lowercases stored emails and adds a **unique index** on `users.email`;
- makes `name`, `email` and `role` NOT NULL;
- deletes orphaned rows, then adds **foreign keys** on responses, sessions, session participants and course–question-set links.

Each model declares a matching `dependent: :destroy` chain (question set → sessions and questions → responses and choices; session and question → feedbacks, #93). `User` also normalizes emails (`strip.downcase`) before validating them.

**Consequences.**
- Bad data is rejected by the database, not just by Rails validations.
- Deleting a user, question set or question removes everything that depends on it, in the right order.
- "John@TAMU.edu" and "john@tamu.edu" are the same account for both sign-up and login.
- New tables need a foreign key and a `dependent:` option from the start, or deletes will fail on the constraint.

## 13. BDD with Cucumber and RSpec, plus coverage and linting

**Context.** The course follows Behaviour-Driven Development: user stories first, then acceptance tests, then code.

**Decision.**
- Every user story gets a **Cucumber** feature written in its own words, driven by Capybara with `rack_test`.
- **RSpec** covers models and controllers, with `shoulda-matchers` and `rails-controller-testing`.
- `DatabaseCleaner` empties the test database at the start of each Cucumber run, because RSpec's `before(:all)` blocks can leave rows behind that clash with the ids in feature tables.
- **SimpleCov** merges RSpec and Cucumber coverage into one report.
- **RuboCop** (Rails Omakase plus the rails, performance and rspec plugins) keeps the style consistent (#83, PR #93).

**Consequences.**
- Acceptance tests document the behaviour in plain language and catch regressions across features. For example, a header change from the styling work showed up as failing registration scenarios.
- Line coverage is above 98%.
- Cucumber steps are shared across features, so changing a step's wording affects several features at once.

## 14. Automatic deploys to Heroku from `main`

**Context.** Several developers needed to deploy without sharing one person's Heroku login, and the live app had to stay in sync with `main`.

**Decision.**
- A GitHub Actions workflow (`.github/workflows/deploy.yml`) runs on every push to `main`. It splits out the `Firbak/` folder with `git subtree split` and pushes it to Heroku.
- It uses the repository secrets `HEROKU_API_KEY` and `HEROKU_APP_NAME`. A concurrency group stops two deploys from running at once.
- The `Procfile` has a `release: bin/rails db:migrate` step, so migrations run on every deploy before the new version takes traffic.

**Consequences.**
- Merging a PR is the deploy, and nobody runs Heroku commands by hand.
- Migrations must be safe to run on live data. For example, #67 deletes orphaned rows before adding its foreign keys.
- Only people with access to the repository settings can rotate the API key.

## 15. Plain CSS with a design-token stylesheet

**Context.** The app needed a consistent, accessible look (#77) without adding a front-end build step.

**Decision.** Use one stylesheet (`app/assets/stylesheets/application.css`) served by Propshaft. It is built on CSS custom properties for colours, spacing and type, has a light/dark theme toggle, and uses shared classes such as `page`, `panel-head`, `pill` and `btn-*`.

**Consequences.**
- No CSS framework and no Node toolchain, which keeps deploys simple.
- Visible text in shared layout elements, such as the header user chip, is also matched by Cucumber steps, so changing it means updating the related features too.
