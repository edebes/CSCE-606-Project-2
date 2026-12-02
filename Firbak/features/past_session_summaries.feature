Feature: professor sees past session summaries by question set
    # Issue #78 - a page with the summaries of past sessions for each
    # question set, so class progress can be seen over time

    As a professor
    So that I can see the progress of my class over time
    I want a page that includes the summaries of past sessions for each question set

Background: two question sets with past sessions
  Given the following users exist:
  | id | name  | email           | password    | role       |
  | 1  | Anne  | anne@gmail.com  | password123 | instructor |
  | 2  | Alice | alice@gmail.com | password123 | student    |

  Given the following question set exists:
  | id | title   | owner_id |
  | 1  | Week 5  | 1        |
  | 2  | Algebra | 1        |
  | 3  | Empty   | 1        |

  Given the following questions exist:
  | id | number | body           | question_set_id |
  | 1  | 1      | What is 3 * 2? | 1               |
  | 2  | 1      | What is 2 + 2? | 2               |

  Given the following choices exist:
  | id | question_id | body | correct | feedback |
  | 1  | 1           | 5    | false   |          |
  | 2  | 1           | 6    | true    |          |
  | 3  | 2           | 3    | false   |          |
  | 4  | 2           | 4    | true    |          |

  Given a past session "1111" for "Week 5" where "Alice" answered incorrectly
  And   a past session "2222" for "Week 5" where "Alice" answered correctly
  And   a past session "3333" for "Algebra" where "Alice" answered correctly
  And   the following session exists:
  | id | question_set_id | host_id | code | status |
  | 99 | 1               | 1       | 9999 | active |

Scenario: professor sees past summaries grouped by question set
  Given I log in as "anne@gmail.com"
  When  I visit the past sessions page
  Then  I should see "Past session summaries"
  And   I should see "Week 5"
  And   I should see "Algebra"
  And   I should see "2222"
  And   I should see "100%"
  And   I should see "+100 points"
  And   I should see "What is 3 * 2?"
  And   I should see "No past sessions yet for this set"
  And   I should not see "9999"

Scenario: professor can open a full summary from the history page
  Given I log in as "anne@gmail.com"
  When  I visit the past sessions page
  And   I open the summary for session "2222"
  Then  I should see "Session summary"

Scenario: a student cannot see the past sessions page
  Given I log in as "alice@gmail.com"
  When  I visit the past sessions page
  Then  I should see "You are not authorized to do that"
