require "rails_helper"

# Issue #78 - stats shown on the past-sessions history page
RSpec.describe Session, "summary stats", type: :model do
  let(:host) do
    User.create!(name: "Anne", email: "anne.stats@tamu.edu",
                 role: "instructor", password: "password123")
  end
  let(:alice) do
    User.create!(name: "Alice", email: "alice.stats@tamu.edu",
                 role: "student", password: "password123")
  end
  let(:bob) do
    User.create!(name: "Bob", email: "bob.stats@tamu.edu",
                 role: "student", password: "password123")
  end
  let(:question_set) { QuestionSet.create!(title: "Stats Set", owner_id: host.id) }
  let(:q1) { Question.create!(number: 1, body: "What is 3 * 2?", question_set_id: question_set.id) }
  let!(:q1_wrong) { Choice.create!(body: "5", correct: false, question: q1) }
  let!(:q1_right) { Choice.create!(body: "6", correct: true, question: q1) }
  let(:live_session) do
    Session.create!(host: host, question_set: question_set, code: "8201", status: "active")
  end

  it "reports answered, participant, correct, and accuracy counts" do
    live_session.participants << alice << bob
    Response.create!(session: live_session, user: alice, question: q1, choice: q1_right, correct: true)
    Response.create!(session: live_session, user: bob, question: q1, choice: q1_wrong, correct: false)
    live_session.end

    expect(live_session.summary_answered_count).to eq(2)
    expect(live_session.summary_participant_count).to eq(2)
    expect(live_session.summary_correct_count).to eq(1)
    expect(live_session.summary_accuracy_percentage).to eq(50)
    expect(live_session.summary_most_missed_question["body"]).to eq("What is 3 * 2?")
  end

  it "has no accuracy when nobody answered" do
    live_session.end

    expect(live_session.summary_accuracy_percentage).to be_nil
    expect(live_session.summary_most_missed_question).to be_nil
  end
end
