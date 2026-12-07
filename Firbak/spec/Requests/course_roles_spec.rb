require "rails_helper"

RSpec.describe "Course role management", type: :request do
  # Create owner, another instructor in the course, and outsider instructor not in the course
  let(:owner) { User.create!(name: "Anne", email: "anne@example.com", role: "instructor", password: "password123") }
  let(:instructor) { User.create!(name: "Iris", email: "iris@example.com", role: "instructor", password: "password123") }
  let(:outside_instructor) do
    User.create!(name: "Omar", email: "omar@example.com", role: "instructor", password: "password123")
  end

  # Create 2 students in the course and the course itself
  let(:student) { User.create!(name: "Alice", email: "alice@example.com", role: "student", password: "password123") }
  let(:other_student) { User.create!(name: "Bob", email: "bob@example.com", role: "student", password: "password123") }
  let!(:course) { Course.create_for(owner, name: "CSCE 606") }

  # Helper function signing in the provided user
  def sign_in(user)
    post login_path, params: { email: user.email, password: "password123" }
  end

  # Helper function for creating PATCH request for updating role of provided user in provided course
  def change_role(course, user, role)
    patch "/courses/#{course.id}/members/#{user.id}", params: { role: role }
  end

  # Make sure instructor and both students are members of the course
  before do
    course.add_member(instructor, "instructor")
    course.add_member(student, "student")
    course.add_member(other_student, "student")
  end

  describe "PATCH /courses/:course_id/members/:user_id" do
    it "allows the course owner to promote a student to TA without changing the user's global or other-course roles" do
      another_course = Course.create_for(owner, name: "CSCE 606 - Section 2")
      another_course.add_member(student, "student")
      sign_in(owner)

      change_role(course, student, "ta")

      expect(response).to redirect_to(courses_path)
      expect(course.reload.role_of(student)).to eq("ta")
      expect(student.reload.role).to eq("student")
      expect(another_course.reload.role_of(student)).to eq("student")
    end

    it "allows a course instructor to promote a student to TA" do
      sign_in(instructor)

      change_role(course, student, "ta")

      expect(response).to redirect_to(courses_path)
      expect(course.reload.role_of(student)).to eq("ta")
    end

    it "allows a course instructor to demote a TA to student" do
      sign_in(instructor)

      change_role(course, other_student, "ta")
      expect(course.reload.role_of(other_student)).to eq("ta")

      change_role(course, other_student, "student")

      expect(response).to redirect_to(courses_path)
      expect(course.reload.role_of(other_student)).to eq("student")
    end

    it "allows only the course owner to promote a member to instructor" do
      sign_in(instructor)

      change_role(course, student, "instructor")

      expect(response).not_to be_successful
      expect(course.reload.role_of(student)).to eq("student")

      sign_in(owner)
      change_role(course, student, "instructor")

      expect(response).to redirect_to(courses_path)
      expect(course.reload.role_of(student)).to eq("instructor")
    end

    it "does not allow a course owner to demote themself" do
      sign_in(owner)

      change_role(course, owner, "ta")

      expect(response).not_to be_successful
      expect(course.reload.role_of(owner)).to eq("instructor")
    end

    it "rejects users who are not instructors in the course" do
      sign_in(student)

      change_role(course, other_student, "ta")

      expect(response).not_to be_successful
      expect(course.reload.role_of(other_student)).to eq("student")
    end

    it "does not grant course permissions based only on a user's global instructor role" do
      sign_in(outside_instructor)

      change_role(course, student, "ta")

      expect(response).not_to be_successful
      expect(course.reload.role_of(student)).to eq("student")
    end

    it "rejects unsupported roles without changing the membership" do
      sign_in(owner)

      change_role(course, student, "admin")

      expect(response).not_to be_successful
      expect(course.reload.role_of(student)).to eq("student")
    end

    it "does not change a user who is not a member of the course" do
      non_member = User.create!(name: "Una", email: "una@example.com", role: "student")
      sign_in(owner)

      change_role(course, non_member, "ta")

      expect(response).not_to be_successful
      expect(course.reload.role_of(non_member)).to be_nil
    end

    it "requires authentication" do
      change_role(course, student, "ta")

      expect(response).to redirect_to(login_path)
      expect(course.reload.role_of(student)).to eq("student")
    end
  end
end
