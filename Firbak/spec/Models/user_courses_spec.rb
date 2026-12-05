require "rails_helper"

RSpec.describe User, type: :model do
  let(:instructor) { User.create!(name: "Anne", email: "anne@tamu.edu", role: "instructor") }
  let(:other)      { User.create!(name: "Ben",  email: "ben@tamu.edu",  role: "instructor") }
  let(:student)    { User.create!(name: "John", email: "john@tamu.edu", role: "student") }

  it "only lets instructors create courses" do
    expect(instructor.can_create_courses?).to be true
    expect(student.can_create_courses?).to be false
  end

  it "lists the courses it owns" do
    course = Course.create_for(instructor, name: "CSCE 606")
    expect(instructor.owned_courses).to contain_exactly(course)
  end

  it "counts a course as taught when its role in the course is instructor" do
    owned  = Course.create_for(instructor, name: "CSCE 606")
    joined = Course.create_for(other, name: "CSCE 121")
    joined.join(instructor, joined.code)
    as_student = Course.create_for(other, name: "CSCE 221")
    as_student.add_member(instructor, :student)

    expect(instructor.taught_courses).to contain_exactly(owned, joined)
  end
end
