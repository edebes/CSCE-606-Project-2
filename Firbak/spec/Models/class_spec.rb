require "rails_helper"

#Spec for Course

RSpec.describe Course, type: :model do
  let(:course)     { Course.create!(name: "CSCE 606", owner: instructor) }
  let(:instructor) { User.create!(name: "Anne",  email: "anne@tamu.edu",  role: "instructor") }
  let(:ta)         { User.create!(name: "Tara",  email: "tara@tamu.edu",  role: "ta") }
  let(:student)    { User.create!(name: "John",  email: "john@tamu.edu",  role: "student") }

  it "requires a name" do
    expect(Course.new(name: "")).not_to be_valid
  end

  describe "#add_member" do
    it "adds users with their role in the course" do
      course.add_member(instructor, :instructor)
      course.add_member(ta, "TA")
      course.add_member(student, :student)

      expect(course.instructors).to contain_exactly(instructor)
      expect(course.tas).to contain_exactly(ta)
      expect(course.students).to contain_exactly(student)
    end

    it "rejects an unknown role" do
      expect(course.add_member(student, :admin)).to be false
      expect(course.member?(student)).to be false
    end

    it "changes the role instead of adding the user twice" do
      course.add_member(student, :student)
      course.add_member(student, :ta)

      expect(course.members.count).to eq(1)
      expect(course.role_of(student)).to eq("ta")
    end
  end

  describe "#remove_member" do
    it "removes a member" do
      course.add_member(student, :student)
      expect(course.remove_member(student)).to be true
      expect(course.member?(student)).to be false
    end

    it "returns false for someone who isn't a member" do
      expect(course.remove_member(student)).to be false
    end
  end

  it "lists only students as enrolled students" do
    course.add_member(instructor, :instructor)
    course.add_member(student, :student)
    expect(course.enrolled_students).to contain_exactly(student)
  end

  it "shows a user's courses" do
    course.add_member(student, :student)
    expect(student.courses).to include(course)
  end

  it "removes memberships when the course is deleted" do
    course.add_member(student, :student)
    course.destroy
    expect(CourseMembership.count).to eq(0)
  end

  describe "owner and join code" do
    it "requires an owner" do
      expect(Course.new(name: "CSCE 606")).not_to be_valid
    end

    it "requires the owner to be an instructor" do
      expect(Course.new(name: "CSCE 606", owner: student)).not_to be_valid
    end

    it "generates a 6-character join code" do
      expect(course.code).to match(/\A[A-Z2-9]{6}\z/)
    end

    it "gives each course a different code" do
      other = Course.create!(name: "CSCE 121", owner: instructor)
      expect(other.code).not_to eq(course.code)
    end
  end

  describe ".create_for" do
    it "makes the owner an instructor member" do
      created = Course.create_for(instructor, name: "CSCE 310")
      expect(created).to be_persisted
      expect(created.role_of(instructor)).to eq("instructor")
    end

    it "saves nothing when the name is blank" do
      created = Course.create_for(instructor, name: "")
      expect(created).not_to be_persisted
      expect(CourseMembership.count).to eq(0)
    end
  end

  describe "#join" do
    it "adds the user with the role on their account" do
      expect(course.join(ta, course.code)).to eq(:ok)
      expect(course.role_of(ta)).to eq("ta")
    end

    it "accepts lowercase codes with spaces around them" do
      expect(course.join(student, " #{course.code.downcase} ")).to eq(:ok)
    end

    it "rejects a wrong or blank code" do
      expect(course.join(student, "ZZZZZZ")).to eq(:invalid_code)
      expect(course.join(student, "")).to eq(:invalid_code)
      expect(course.member?(student)).to be false
    end

    it "doesn't change the role of someone already in the course" do
      course.add_member(student, :ta)
      expect(course.join(student, course.code)).to eq(:already_member)
      expect(course.role_of(student)).to eq("ta")
    end
  end

  it "lists the roster instructors first, then TAs, then students" do
    course.add_member(student, :student)
    course.add_member(ta, :ta)
    course.add_member(instructor, :instructor)
    expect(course.roster.map(&:user)).to eq([ instructor, ta, student ])
  end

  it "keeps its sessions when deleted, just without a course" do
    set = QuestionSet.create!(title: "Week 1", owner: instructor)
    course.question_sets << set
    live = Session.start(question_set_id: set.id, host: instructor, course: course)
    course.destroy
    expect(live.reload.course_id).to be_nil
  end
end