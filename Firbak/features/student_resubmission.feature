Feature: Resubmitting an answer after feedback
  As a student, so that I can correct my mistakes in the same session,
  I want to be able to resubmit my answer after receiving feedback on a wrong one.

  Background:
    Given a question "2 + 2 = ?" with an incorrect choice "3" and feedback "Check your addition."
    And the question has a correct choice of "4"
    And an instructor has launched a session for the question set
    And I am signed in as a student

  Scenario: Student resubmits after an incorrect answer and gets it right
    Given I have joined the session with the correct code
    When I answer with "3"
    Then I should see the feedback "Check your addition."
    When I answer with "4"
    Then I should see "Correct!"

  Scenario: Student can resubmit more than once after repeated wrong answers
    Given I have joined the session with the correct code
    When I answer with "3"
    Then I should see the feedback "Check your addition."
    When I answer with "3"
    Then I should see the feedback "Check your addition." again
    And 2 answers should have been recorded for the question

  Scenario: Resubmit button does not appear after a correct first answer
    Given I have joined the session with the correct code
    When I answer with "4"
    Then I should see "Correct!"
    And I should not see a "Resubmit" button

  Scenario: A student cannot submit an answer after the session ends
    Given I have joined the session with the correct code
    When the instructor ends the session
    Then I should not be able to submit an answer
    When I attempt to submit an answer directly
    Then I should see an error indicating the session has ended
    And the answer should not have been recorded

  Scenario: A user who has not joined the session cannot resubmit
    Given a session is active for a question set
    But I have not joined the session
    When I attempt to resubmit an answer directly
    Then I should see an error indicating I am not part of the session
