Feature: instructor manages question sets
    # Issue #1 - Acceptance test that an instructor can make persistent changes
    # (create, edit, and delete a question set)

    As an instructor
    So that I can reuse worked examples across lectures
    I want to create, edit, and delete question sets that stay saved to my account

Background: two instructors and a student, each instructor owns one set

  Given the following users exist:
  | id | name | email          | password    | role       |
  | 1  | Anne | anne@gmail.com | password123 | instructor |
  | 2  | Ben  | ben@gmail.com  | password123 | instructor |
  | 3  | John | john@gmail.com | password123 | student    |

  Given the following question set exists:
  | id | title          | owner_id |
  | 1  | Howdy          | 1        |
  | 2  | Physics Review | 2        |

  Given I log in as "anne@gmail.com"

Scenario: create a question set
  When I create a question set "Week 5"
  Then I should see "Edit Question Set"
  And  the question set "Week 5" should be listed

Scenario: add  a question with answer choices to a set
  When I add the question "What is 3 * 2?" to the question set "Howdy" with choices:
  | body | correct | feedback                          |
  | 5    | false   | Check the operator: that is 3 + 2 |
  | 6    | true    |                                   |
  | 8    | false   | Count again: three groups of two  |
  Then I should see "Question created."
  And  I should see "What is 3 * 2?"
  And  the question "What is 3 * 2?" should have the correct answer "6"

Scenario: edit a question set
  When I rename the question set "Howdy" to "Week 5 Review"
  Then I should see "Question set updated"
  And  the question set "Week 5 Review" should be listed
  And  the question set "Howdy" should not be listed

Scenario: changes are still there after logging out and back in
  When I rename the question set "Howdy" to "Week 5 Review"
  And  I log out
  And  I log in as "anne@gmail.com"
  Then the question set "Week 5 Review" should be listed

Scenario: delete a question set
  When I delete the question set "Howdy"
  Then I should see "Question set deleted"
  And  the question set "Howdy" should not be listed

Scenario: delete a question from a set
  When I add the question "What is 3 * 2?" to the question set "Howdy" with choices:
  | body | correct | feedback |
  | 5    | false   | Nope     |
  | 6    | true    |          |
  And  I delete the question "What is 3 * 2?"
  Then I should see "Question deleted."
  And  I should not see "What is 3 * 2?"

Scenario: cannot delete a question set while it has a live session
  Given the following session exists:
  | id | question_set_id | host_id | code | status |
  | 1  | 1               | 1       | 1234 | active |
  When I delete the question set "Howdy"
  Then I should see "End this set's live session before deleting it"
  And  the question set "Howdy" should be listed

Scenario: cannot delete a question while its set has a live session
  When I add the question "What is 3 * 2?" to the question set "Howdy" with choices:
  | body | correct | feedback |
  | 5    | false   | Nope     |
  | 6    | true    |          |
  And  the following session exists:
  | id | question_set_id | host_id | code | status |
  | 1  | 1               | 1       | 1234 | active |
  And  I delete the question "What is 3 * 2?"
  Then I should see "End this set's live session before deleting its questions"
  And  I should see "What is 3 * 2?"

Scenario: a question set can be deleted once its session has ended
  Given the following session exists:
  | id | question_set_id | host_id | code | status |
  | 1  | 1               | 1       | 1234 | ended  |
  When I delete the question set "Howdy"
  Then I should see "Question set deleted"
  And  the question set "Howdy" should not be listed

Scenario: cannot save a question with no correct answer
  When I add the question "What is 3 * 2?" to the question set "Howdy" with choices:
  | body | correct | feedback |
  | 5    | false   | Nope     |
  | 6    | false   |          |
  Then I should see "Each question must have a correct answer"

Scenario: cannot edit a question so that no answer is correct
  When I add the question "What is 3 * 2?" to the question set "Howdy" with choices:
  | body | correct | feedback |
  | 5    | false   | Nope     |
  | 6    | true    |          |
  And  I edit the question "What is 3 * 2?" so that no answer is correct
  Then I should see "Each question must have a correct answer"
  And  the question "What is 3 * 2?" should have the correct answer "6"

Scenario: cannot save a question set without a title
  When I create a question set ""
  Then I should see "New Question Set"
  And  no question set titled "" should exist

Scenario: an instructor cannot see or edit another instructor's set
  Then the question set "Physics Review" should not be listed
  When I try to edit the question set "Physics Review"
  Then I should see "You are not authorized to do that"

Scenario: a student cannot create question sets
  When I log out
  And  I log in as "john@gmail.com"
  And  I go to the new question set page
  Then I should see "You are not authorized to do that"
