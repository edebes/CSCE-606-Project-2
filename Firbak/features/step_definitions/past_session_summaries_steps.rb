# Steps for features/past_session_summaries.feature (issue #78).
#
# Shared steps reused (do not redefine):
#   - setup tables and "I should see {string}" / "I should not see {string}"
#     from feedbacks_steps.rb
#   - "I log in as {string}" from authentication_steps.rb
#
# What the app must provide:
#   - GET /history (session_history_path) listing ended sessions grouped by
#     question set, each row linking to its full summary

def create_past_session(code, set_title, student_name, correctly)
  question_set = QuestionSet.find_by!(title: set_title)
  student = User.find_by!(name: student_name)
  question = question_set.questions.order(:number).first
  choice = question.choices.find_by!(correct: correctly)

  live_session = Session.create!(
    question_set: question_set, host: question_set.owner,
    code: code, status: "active", summary: {}
  )
  live_session.participants << student
  Response.create!(session: live_session, user: student, question: question,
                   choice: choice, correct: choice.correct)
  live_session.end
  live_session
end

Given("a past session {string} for {string} where {string} answered correctly") do |code, set_title, student_name|
  create_past_session(code, set_title, student_name, true)
end

Given("a past session {string} for {string} where {string} answered incorrectly") do |code, set_title, student_name|
  create_past_session(code, set_title, student_name, false)
end

When("I visit the past sessions page") do
  visit session_history_path
end

When("I open the summary for session {string}") do |code|
  live_session = Session.find_by!(code: code)
  within("tr", text: code) do
    click_link "Summary"
  end
  expect(live_session).to be_present
end
