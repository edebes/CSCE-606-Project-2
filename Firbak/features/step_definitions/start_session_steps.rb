# Steps for features/start_session.feature (issue #12).
#
# Setup steps (users, question sets, questions, choices), "I log in as" and
# "I should see {string}" are reused from feedbacks_steps.rb and
# authentication_steps.rb - not redefined, to avoid "Ambiguous step" errors.
#
# The model is called Session to match the other step files; if the team
# renames it (e.g. GameSession), change it here too.
#
# What the app must provide:
#   - the question sets page lists each set in its own table row with a
#     "Start session" button (a plain form button, so it works without JavaScript)
#   - route: launch_session_question_set_path(question_set), a POST that
#     creates the session (QuestionSetsController#launch_session in the design doc)
#   - on success, redirect to the session page showing "Session started" and
#     the join code

Given("the question set {string} is in the course {string}") do |title, course_name|
  Course.find_by!(name: course_name).question_sets << QuestionSet.find_by!(title: title)
end

When("I go to the question sets page") do
  visit question_sets_path
end

When("I start a session on the question set {string}") do |title|
  visit question_sets_path
  within("tr", text: title) { click_button "Start session" }
end

When("I try to start a session on the question set {string}") do |title|
  question_set = QuestionSet.find_by!(title: title)
  page.driver.submit :post, launch_session_question_set_path(question_set), {}
end

Then("I should see the join code for {string}") do |title|
  session = Session.where(question_set: QuestionSet.find_by!(title: title)).order(:created_at).last
  expect(session).not_to be_nil
  expect(page).to have_content(session.code)
end

Then("a live session should exist for {string}") do |title|
  question_set = QuestionSet.find_by!(title: title)
  expect(Session.where(question_set: question_set, status: "active")).to exist
end

Then("the session for {string} should belong to the course {string}") do |title, course_name|
  session = Session.where(question_set: QuestionSet.find_by!(title: title)).order(:created_at).last
  expect(session.course).to eq(Course.find_by!(name: course_name))
end

Then("the question set {string} should have no {string} button") do |title, label|
  within("tr", text: title) { expect(page).to have_no_button(label) }
end

Then("no session should exist for {string}") do |title|
  question_set = QuestionSet.find_by!(title: title)
  expect(Session.where(question_set: question_set)).not_to exist
end

Then("the live sessions for {string} should have different join codes") do |title|
  codes = Session.where(question_set: QuestionSet.find_by!(title: title), status: "active").pluck(:code)
  expect(codes.size).to eq(2)
  expect(codes.uniq.size).to eq(2)
end
