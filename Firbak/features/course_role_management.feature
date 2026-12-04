Feature: Course role management
  As an instructor
  I want to manage course members' roles
  So that I can grant teaching and course-management access appropriately

  Background:
    Given the following users exist:
      | id | name  | email             | password    | role       |
      | 1  | Anne  | anne@example.com  | password123 | instructor |
      | 2  | Iris  | iris@example.com  | password123 | instructor |
      | 3  | Theo  | theo@example.com  | password123 | ta         |
      | 4  | Alice | alice@example.com | password123 | student    |
    And the following course exists:
      | name     | code   | owner_email      |
      | CSCE 606 | ABC234 | anne@example.com |
    And "Theo" is a "ta" in the course "CSCE 606"
    And "Alice" is a "student" in the course "CSCE 606"

  Scenario: The owner assigns a student as a TA
    Given I log in as "anne@example.com"
    When I go to the courses page
    Then the role selector for "Alice" should offer "Student", "TA", and "Instructor"
    When I change "Alice"'s role in "CSCE 606" to "TA"
    Then the roster for "CSCE 606" should list "Alice" as "TA"
    When I log out
    And I log in as "alice@example.com"
    And I go to the courses page
    Then I should see "Your role: TA"

  Scenario: The course owner can promote a member to instructor
    Given I log in as "anne@example.com"
    When I go to the courses page
    And I change "Theo"'s role in "CSCE 606" to "Instructor"
    Then the roster for "CSCE 606" should list "Theo" as "Instructor"

  Scenario: A course instructor can assign TAs but not add instructors
    Given "Iris" is a "instructor" in the course "CSCE 606"
    And I log in as "iris@example.com"
    When I go to the courses page
    Then the role selector for "Alice" should not offer "Instructor"
    When I change "Alice"'s role in "CSCE 606" to "TA"
    Then the roster for "CSCE 606" should list "Alice" as "TA"

  Scenario Outline: Non-instructors see their course role as text rather than an editable control
    Given I log in as "<email>"
    When I go to the courses page
    Then I should see "Your role: <label>"
    And I should not see a role selector

    Examples:
      | email             | label   |
      | theo@example.com  | TA      |
      | alice@example.com | Student |
