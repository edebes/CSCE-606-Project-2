### Data Model
- `courses.owner_id` (FK users, required) and `courses.code` (unique, 6 chars, A–Z/2–9).
- `sessions.course_id` (FK courses, optional; set to null if the course is deleted).
- Routes: `GET /courses`, `GET /courses/new`, `POST /courses`, `POST /courses/join`.