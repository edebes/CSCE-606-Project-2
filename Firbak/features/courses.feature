Feature: courses
    # Issue #63 - instructors create courses, everyone joins with a code, instructors see who is in each course

    As an instructor
    So that I can easily manage my classes
    I want to be able to see all my courses and students enrolled in those courses

Background: an instructor owns one course

  Given the following users exist:
  | id | name  | email           | password    | role       |
  | 1  | Anne  | anne@gmail.com  | password123 | instructor |
  | 2  | Theo  | theo@gmail.com  | password123 | TA         |
  | 3  | Alice | alice@gmail.com | password123 | student    |
  | 4  | Bob   | bob@gmail.com   | password123 | student    |

  Given the following course exists:
  | name     | code   | owner_email    |
  | CSCE 606 | ABC234 | anne@gmail.com |

Scenario: instructor creates a course
  Given I log in as "anne@gmail.com"
  When  I create a course named "CSCE 310"
  Then  I should see "Course created"
  And   I should see "CSCE 310"
  And   the roster for "CSCE 310" should list "Anne" as "Instructor"

Scenario: student joins a course with its code
  Given I log in as "alice@gmail.com"
  When  I join the course with code "ABC234"
  Then  I should see "Joined CSCE 606"
  And   I should see "Your role: Student"
  And   I should see "Progress"
  And   I should not see a roster
  And   "Alice" should be a "student" in the course "CSCE 606"

Scenario: TA joins with a lowercase code
  Given I log in as "theo@gmail.com"
  When  I join the course with code "abc234"
  Then  I should see "Your role: TA"
  And   "Theo" should be a "ta" in the course "CSCE 606"

Scenario: wrong code shows a clear error
  Given I log in as "bob@gmail.com"
  When  I join the course with code "ZZZZZZ"
  Then  I should see "Invalid course code"
  And   I should see "You are not in any courses yet."

Scenario: instructor sees everyone in their course and their role
  Given "Theo" is a "ta" in the course "CSCE 606"
  And   "Alice" is a "student" in the course "CSCE 606"
  And   I log in as "anne@gmail.com"
  When  I go to the courses page
  Then  I should see "ABC234"
  And   the roster for "CSCE 606" should list "Anne" as "Instructor"
  And   the roster for "CSCE 606" should list "Theo" as "TA"
  And   the roster for "CSCE 606" should list "Alice" as "Student"

Scenario: students can't create courses
  Given I log in as "alice@gmail.com"
  When  I go to the courses page
  Then  I should not see "New course"
  When  I visit the new course page
  Then  I should see "You are not authorized to do that"