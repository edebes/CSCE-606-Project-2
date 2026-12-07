# User Guide
This document serves as a guide for users on how to use Firbak, whether they are instructors or students.

## Getting started
To use Firbak, all you have to do is visit this website:
https://firbak-csce606-619e9a474ba3.herokuapp.com/

It will take you to a login page, where you have the option to sign up as a new user or log in as an existing user. Signing up requires the user's name, email, and a password of their choosing. Creating the account adds them as a student. Logging in just requires the user's email and password.

## Roles
After creating an account or logging in, users will see different screens depending on their role. If they are a student, they will immediately see a screen asking them to join a session, and along the header bar on the top right, they will see their name, tabs for "courses" and "join", and a logout button. TAs at this point will see the same view as the students. Instructors, on the other hand, will be brought to a page containing all of their question sets they have made, and along the top they will have the additional tabs of "question sets" and "history".

## Joining a course
Whether a student, TA, or instructor, in order to access most of the application's abilities, you must be a part of a course. To manage this, navigate to the courses page by clicking on the "courses" tab in the top right.

### Instructors:
Instructors will see all of the courses they are a part of (created or joined), as well as the participants for each course as they join, a button to create courses, and a section to join a course. To create a course, click the "create" button, enter the name of the course to create, and hit "Create course". It will take you back to the courses page, and it should be listed under the courses they are a part of. In the course details section, the course name, code, and the user's current role are listed, along with the participants in the course. Their roles are also listed, and instructors have the ability to change the roles of any user in their course to promote students to be TAs or instructors as needed. Course owners have full control over all participants, while other instructors that join can change the roles of other participants except for the owner. To join a course, just enter the designated course code into the "join a course" section.

### Students and TAs:
Students and TAs have the same view, which is just the "join a course" section and a list of the courses they are a part of. As with instructors, in order to join a course, the user must enter in the course code and hit "join", where they will then see the course in their list of courses.

## Question sets

Only instructors have access to question sets, which they get to either by logging in or clicking the "question sets" tab on the top right. From this page, instructors can create question sets, edit them, set what courses they are a part of, start sessions on them, join ongoing sessions, and look at past sessions.

### Create and edit a question set:

To create a question set, users must click the "create a question set" button, which will take them to a page where they enter in the name of the question set and click "create", after which they will be taken to the "edit" page for the question set and the empty question set will appear in the list of questions sets owned by the user. To add questions, click "edit" on the question set of choice and it will take you to the edit page, where you can edit the title, add/edit questions, and manage what courses the question set belongs to. To add a question, click the "new question" button and it will take you to a page to enter in the question details, such as the question body, answer choices, and feedback for each choice. A question body and correct answer must be chosen, or else the question will not be created. When everything is filled out, click "create" to add the question to the set. The "edit question" button takes you back to the page to edit the details, and the delete button will remove it from the question set. Back on the question sets menu, each question set lists the number of questions, what courses it is a part of, and buttons to edit and delete the question set, as well as look at the sessions history of that question set and start a session on it. Both questions and question sets cannot be deleted if there is a session currently being run on it.

### Session history:
To look at the history of sessions on all question sets, click on the "past sessions" button on the top right to visit the history page, which shows all of the sessions ran on each question set, as well as the statistics of each session (accuracy, number of participants and answers given, date, which question was most missed, and the summary link of the session (more on this later)). It will also show the question set's accuracy over time. To see a specific question set's history, then on the question sets page click on the "history" button and it will take you to the specific section in the past sessions page.

### Starting sessions:

To start a session on a question set, ensure it is a part of a course by editing the question set and selecting the corresponding course towards the bottom of the page and then hit start session (there won't be a "Start session" button until a question set is added to a course). This will take the user to the live session page, which lists the session join code, the list of session participants as they join, and the option to refresh the page (to see new participants) or end the session.

## Joining a session

For students and TAs, to join a session you must navigate to the join session page by either logging in or clicking the "Join" button on the top right. For instructors, you must navigate to the page by clicking the button on the top right or click the "Join a session" button on the question sets page. When on the page, users must enter in the code of their target session and click the "Join session" button to join the session. If the user is not a part of the course the question set is hosting on or the session has already ended, then the join will fail.

## Navigating through sessions

### Students:

When a student joins a session, they are presented with the first question of the question set. They must choose an answer and hit submit to register their choice. If the choice is wrong, they stay on the question and receive the feedback associated with the choice. They may also receive live feedback from instructors and TAs if they have any (more on this in instructors and TAs section below). If the choice is right, then they move on to the next question. Students also have the option to refresh the page (to check for live feedback) or leave the session. If they leave, then they can rejoin by typing in the code again and they will be brought back to the question they left off on. Once the user makes it through all of the questions, they will be informed that they have completed the question set and can leave the session. If the session ends at any point while still moving through it, they will be informed that the session is ended and they will be unable to continue through the set.

### Instructors and TAs:

Instructors and TAs have the same view when they join a session: the join code, and a list of the student participants. Next to each participant is the question they are on, their status ("needs help" if getting wrong answers, "on track" if not struggling, and "complete" if they have finished), and the option to give them live feedback. To do so, click on "live feedback" for the target user, which will bring you to the live feedback page, where you can type out the feedback you want to give and hit "send feedback" to bring you back to the live session page and have the live feedback appear on the targeted user's session page. There is also a button to refresh the page and leave the session, but only the owner of the session (the one who started it) has the option to end the session.

## Session summaries

When the session is ended, all users are removed from the session. However, the instructor will be brought to a separate screen that shows the summary of the session. This report shows the most missed question and the statistics of all the answer choices for each of the questions (on the first attempt to answer the question). The owner can navigate back to the main website after this, but if they wish to see it again then they can go back to the question sets page, go to the session history page, and click on "summary" next to the target session.
