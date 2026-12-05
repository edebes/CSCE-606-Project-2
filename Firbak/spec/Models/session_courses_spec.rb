require "rails_helper"

RSpec.describe Session, type: :model do
  let(:instructor) { User.create!(name: "Anne", email: "anne@tamu.edu", role: "instructor") }
  let(:set)        { QuestionSet.create!(title: "Week 1", owner: instructor) }
  let(:course)     { Course.create_for(instructor, name: "CSCE 606") }

  it "starts without a course" do
    expect(Session.start(question_set_id: set.id, host: instructor).course).to be_nil
  end

  it "starts in a course that uses the question set" do
    course.question_sets << set
    live = Session.start(question_set_id: set.id, host: instructor, course: course)
    expect(course.sessions).to include(live)
  end

  it "won't start in a course that doesn't use the question set" do
    expect {
      Session.start(question_set_id: set.id, host: instructor, course: course)
    }.to raise_error(ActiveRecord::RecordInvalid, /not part of this course/)
  end
end
