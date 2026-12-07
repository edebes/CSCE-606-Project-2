Given "a question {string} with an incorrect choice {string} and feedback {string}" do |body, choice_body, feedback|
  @question_body = body
  @wrong_choice_attributes = { body: choice_body, correct: false, feedback: feedback }
end

Given "the question has a correct choice of {string}" do |choice_body|
  @correct_choice_attributes = { body: choice_body, correct: true }
end

Given "an instructor has launched a session for the question set" do
  password = "password123"
  @instructor = User.create!(
    name: "Resubmission Instructor",
    email: "instructor-#{SecureRandom.hex(6)}@example.test",
    role: "instructor",
    password: password,
    password_confirmation: password
  )
  question_set = QuestionSet.create!(title: "Resubmission set", owner: @instructor)
  @question = question_set.questions.create!(body: @question_body, number: 1)
  @wrong_choice = @question.choices.create!(@wrong_choice_attributes)
  @correct_choice = @question.choices.create!(@correct_choice_attributes)
  @course = Course.create_for(@instructor, name: "Resubmission course")
  @course.question_sets << question_set
  @session = Session.start(question_set_id: question_set.id, host: @instructor, course: @course)
end

Given "I am signed in as a student" do
  password = "password123"
  @student = User.create!(
    name: "Resubmission Student",
    email: "student-#{SecureRandom.hex(6)}@example.test",
    role: "student",
    password: password,
    password_confirmation: password
  )
  @course&.add_member(@student, "student")
  visit login_path
  fill_in "Email", with: @student.email
  fill_in "Password", with: password
  click_button "Log in"
end

Given "I have joined the session with the correct code" do
  visit join_session_path
  fill_in "Session code", with: @session.code
  click_button "Join"
end

Given "a session is active for a question set" do
  expect(@session).to be_active
end

Given "I have not joined the session" do
  @session.participants.delete(@student)
end

When "the instructor ends the session" do
  @session.end
  visit session_path(@session)
end

When "I attempt to resubmit an answer directly" do
  @response_count_before_attempt = @session.responses.count
  page.driver.submit :post, session_responses_path(@session), { choice_id: @wrong_choice.id }
end

When "I attempt to submit an answer directly" do
  @response_count_before_attempt = @session.responses.count
  page.driver.submit :post, session_responses_path(@session), { choice_id: @wrong_choice.id }
end

Then "I should see the feedback {string}" do |text|
  expect(page).to have_content(text)
end

Then "I should see the feedback {string} again" do |text|
  expect(page).to have_content(text)
end

Then "I should see a {string} button" do |label|
  expect(page).to have_button(label)
end

Then "I should see an error indicating I am not part of the session" do
  expect(page).to have_content("You are not a participant in this session.")
end

Then "I should see an error indicating the session has ended" do
  expect(page).to have_content("Session has ended.")
end

Then "{int} answers should have been recorded for the question" do |count|
  expect(@session.responses.where(user: @student, question: @question).count).to eq(count)
end

Then "the answer should not have been recorded" do
  expect(@session.responses.count).to eq(@response_count_before_attempt)
end
