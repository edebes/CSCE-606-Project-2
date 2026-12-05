require 'rails_helper'

RSpec.describe QuestionSet, type: :model do
  let(:owner) { User.create!(name: "Anne", email: "anne.qsmodel@tamu.edu", role: "instructor") }
  let(:question_set) { QuestionSet.create!(title: "Week 5", owner: owner) }

  it { is_expected.to validate_presence_of(:title) }
  it { is_expected.to validate_presence_of(:owner) }
  it { is_expected.to belong_to(:owner).class_name("User") }
  it { is_expected.to have_many(:questions).dependent(:destroy) }
  it { is_expected.to have_many(:sessions).dependent(:destroy) }
  it { is_expected.to have_and_belong_to_many(:courses) }

  describe "#live_session?" do
    it "is false with no sessions" do
      expect(question_set.live_session?).to be(false)
    end

    it "is true while a session is active and false once it ends" do
      live = Session.start(question_set_id: question_set.id, host: owner)
      expect(question_set.live_session?).to be(true)

      live.end
      expect(question_set.live_session?).to be(false)
    end
  end
  
  it "adds a question" do
    question = question_set.add_question(number: 1, body: "What is 3 * 2?")

    expect(question).to be_persisted
    expect(question_set.questions).to contain_exactly(question)
  end

  it "removes a question" do
    question = question_set.add_question(number: 1, body: "What is 3 * 2?")
    question_set.remove_question(question)

    expect(question_set.questions.reload).to be_empty
    expect(Question.where(id: question.id)).to be_empty
  end

  it "can be deleted after it has been used in a session with live feedback" do
    student = User.create!(name: "John", email: "john.qsmodel@tamu.edu", role: "student")
    question = question_set.add_question(number: 1, body: "What is 3 * 2?")
    choice = question.add_choice(body: "6", correct: true)
    live = Session.start(question_set_id: question_set.id, host: owner)
    live.participants << student
    live.submit_response(student, question, choice)
    Feedback.create!(session: live, question: question, to_user: student, from_user: owner, content: "Nice")

    expect { question_set.destroy }.to change(Feedback, :count).by(-1)
    expect(QuestionSet.where(id: question_set.id)).to be_empty
  end
end