Feature: users log in and out

    As a user
    So that only I can use my account
    I want to log in with my own password and be asked to log in when I am not

Background: one account of each role

  Given the following users exist:
  | id | name  | email           | password    | role       |
  | 1  | Anne  | anne@gmail.com  | password123 | instructor |
  | 2  | Alice | alice@gmail.com | password123 | student    |

Scenario: an instructor logs in and lands on their question sets
  When  I log in as "anne@gmail.com"
  Then  I should see "Logged in"
  And   I should be on the question sets page

Scenario: a wrong password is rejected
  When  I log in as "anne@gmail.com" with the password "wrongpassword"
  Then  I should see "Invalid email or password"
  And   I should be on the login page

Scenario: an unknown email is rejected
  When  I log in as "nobody@gmail.com" with the password "password123"
  Then  I should see "Invalid email or password"

Scenario: a logged-out user is sent to the login page
  When  I go to the question sets page
  Then  I should see "You must log in first"
  And   I should be on the login page

Scenario: a logged-in user cannot open the sign up page
  Given I log in as "alice@gmail.com"
  When  I am on the sign up page
  Then  I should see "You are already logged in."
  And   I should see "Join a session"

Scenario: logging out
  Given I log in as "alice@gmail.com"
  When  I log out
  Then  I should see "Logged out"
  And   I should be on the login page