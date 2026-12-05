require "rails_helper"

RSpec.describe CoursesController, type: :controller do
  let(:instructor) { User.create!(name: "Anne",  email: "anne@tamu.edu",  role: "instructor") }
  let(:ta)         { User.create!(name: "Tara",  email: "tara@tamu.edu",  role: "ta") }
  let(:student)    { User.create!(name: "John",  email: "john@tamu.edu",  role: "student") }
  let!(:course)    { Course.create_for(instructor, name: "CSCE 606") }

  def log_in(user)
    session[:user_id] = user.id
  end

  describe "GET #index" do
    it "requires login" do
      get :index
      expect(response).to redirect_to(login_path)
    end

    it "shows only the user's own courses" do
      Course.create_for(instructor, name: "CSCE 121")
      course.add_member(student, :student)
      log_in(student)

      get :index
      expect(response).to have_http_status(:ok)
      expect(assigns(:courses)).to contain_exactly(course)
    end
  end

  describe "GET #new" do
    it "is for instructors only" do
      log_in(student)
      get :new
      expect(response).to redirect_to(join_session_path)
      expect(flash[:alert]).to eq("You are not authorized to do that")
    end

    it "renders for an instructor" do
      log_in(instructor)
      get :new
      expect(response).to have_http_status(:ok)
    end
  end

  describe "POST #create" do
    it "creates a course owned by the instructor" do
      log_in(instructor)
      expect {
        post :create, params: { course: { name: "CSCE 310" } }
      }.to change(Course, :count).by(1)

      created = Course.find_by!(name: "CSCE 310")
      expect(created.owner).to eq(instructor)
      expect(created.role_of(instructor)).to eq("instructor")
      expect(response).to redirect_to(courses_path)
    end

    it "shows the form again when the name is blank" do
      log_in(instructor)
      post :create, params: { course: { name: "" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response).to render_template(:new)
    end

    it "doesn't let a TA or student create a course" do
      [ ta, student ].each do |user|
        log_in(user)
        expect {
          post :create, params: { course: { name: "Sneaky" } }
        }.not_to change(Course, :count)
      end
    end
  end

  describe "POST #join" do
    it "adds a student with the student role" do
      log_in(student)
      post :join, params: { course_code: course.code }
      expect(course.role_of(student)).to eq("student")
      expect(flash[:notice]).to eq("Joined CSCE 606")
    end

    it "adds a TA with the TA role" do
      log_in(ta)
      post :join, params: { course_code: course.code.downcase }
      expect(course.role_of(ta)).to eq("ta")
    end

    it "ignores a role sent in the params" do
      log_in(student)
      post :join, params: { course_code: course.code, role: "instructor" }
      expect(course.role_of(student)).to eq("student")
    end

    it "rejects a wrong code" do
      log_in(student)
      post :join, params: { course_code: "ZZZZZZ" }
      expect(course.member?(student)).to be false
      expect(flash[:alert]).to eq("Invalid course code")
    end

    it "says so when the user is already in the course" do
      log_in(instructor)
      post :join, params: { course_code: course.code }
      expect(flash[:notice]).to eq("You are already in CSCE 606")
    end
  end
end
