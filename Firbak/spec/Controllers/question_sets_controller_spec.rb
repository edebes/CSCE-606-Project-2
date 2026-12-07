require 'rails_helper'

RSpec.describe QuestionSetsController, type: :controller do
  render_views

  def create_user!(name, email, role)
    User.create!(name: name, email: email, role: role,
                 password: "password123", password_confirmation: "password123")
  end

  def log_in(user)
    session[:user_id] = user.id
  end

  let!(:anne) { create_user!("Anne", "anne.qs@tamu.edu", "instructor") }
  let!(:ben) { create_user!("Ben", "ben.qs@tamu.edu", "instructor") }
  let!(:john) { create_user!("John", "john.qs@tamu.edu", "student") }

  let!(:howdy) { QuestionSet.create!(title: "Howdy", owner: anne) }
  let!(:physics) { QuestionSet.create!(title: "Physics Review", owner: ben) }

  let(:course) { Course.create_for(anne, name: "CSCE 606") }

  def add_question(set)
    question = Question.create!(question_set: set, number: 1, body: "What is 3 * 2?")
    question.add_choice(body: "5", correct: false, feedback: "That is 3 + 2")
    question.add_choice(body: "6", correct: true)
    question
  end

  describe "authentication" do
    it "sends a logged-out user to the login page" do
      get :index
      expect(response).to redirect_to(login_path)
      expect(flash[:alert]).to eq("You must log in first")
    end
  end

  describe "GET #index" do
    it "lists only the instructor's own sets" do
      log_in(anne)
      get :index

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Howdy")
      expect(response.body).not_to include("Physics Review")
      expect(response.body).to include("Delete")
    end

    it "shows a student no sets" do
      log_in(john)
      get :index

      expect(response.body).to include("No question sets available.")
    end

    it "offers a course picker, with no blank choice, for sets used in the instructor's courses" do
      howdy.courses << course
      log_in(anne)
      get :index

      expect(response.body).to include("CSCE 606")
      expect(response.body).to include("Start session")
      expect(response.body).not_to include("No course")
    end

    it "has no Start session button for a set that is in no course" do
      log_in(anne)
      get :index

      expect(response.body).not_to include("Start session")
      expect(response.body).to include("Add this set to a course to start a session")
    end
  end

  describe "GET #new" do
    it "shows the form to an instructor" do
      log_in(anne)
      get :new

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("New Question Set")
    end

    it "does not let a student in" do
      log_in(john)
      get :new

      expect(response).to redirect_to(join_session_path)
      expect(flash[:alert]).to eq("You are not authorized to do that")
    end
  end

  describe "POST #create" do
    it "creates a set owned by the instructor and opens it for editing" do
      log_in(anne)

      expect { post :create, params: { question_set: { title: "Week 5" } } }.to change(QuestionSet, :count).by(1)

      set = QuestionSet.find_by!(title: "Week 5")
      expect(set.owner).to eq(anne)
      expect(response).to redirect_to(edit_question_set_url(set))
      expect(flash[:success]).to eq("New Question Set successfully added!")
    end

    it "shows the form again for a blank title" do
      log_in(anne)

      expect { post :create, params: { question_set: { title: "" } } }.not_to change(QuestionSet, :count)
      expect(flash[:error]).to eq("Question Set creation failed")
    end

    it "does not let a student create a set" do
      log_in(john)

      expect { post :create, params: { question_set: { title: "Week 5" } } }.not_to change(QuestionSet, :count)
      expect(flash[:alert]).to eq("You are not authorized to do that")
    end
  end

  describe "GET #edit" do
    it "shows the owner the edit form with their courses" do
      course
      log_in(anne)
      get :edit, params: { id: howdy.id }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Courses using this set")
    end

    it "does not let another instructor edit the set" do
      log_in(anne)
      get :edit, params: { id: physics.id }

      expect(response).to redirect_to(question_sets_path)
      expect(flash[:alert]).to eq("You are not authorized to do that")
    end
  end

  describe "PATCH #update" do
    before { log_in(anne) }

    it "renames the set" do
      patch :update, params: { id: howdy.id, question_set: { title: "Week 5 Review" } }

      expect(howdy.reload.title).to eq("Week 5 Review")
      expect(response).to redirect_to(question_sets_path)
      expect(flash[:notice]).to eq("Question set updated")
    end

    it "shows the form again for a blank title" do
      patch :update, params: { id: howdy.id, question_set: { title: "" } }

      expect(howdy.reload.title).to eq("Howdy")
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Title can&#39;t be blank")
    end

    it "sets only the courses the instructor teaches and keeps other instructors' links" do
      bens_course = Course.create_for(ben, name: "PHYS 101")
      howdy.courses << bens_course

      patch :update, params: { id: howdy.id, question_set: { title: "Howdy", course_ids: [ "", course.id.to_s ] } }

      expect(howdy.reload.courses).to contain_exactly(course, bens_course)
    end
  end

  describe "DELETE #destroy" do
    it "deletes the owner's set" do
      log_in(anne)

      expect { delete :destroy, params: { id: howdy.id } }.to change(QuestionSet, :count).by(-1)
      expect(response).to redirect_to(question_sets_path)
      expect(flash[:notice]).to eq("Question set deleted")
    end

    it "does not let another instructor delete the set" do
      log_in(anne)

      expect { delete :destroy, params: { id: physics.id } }.not_to change(QuestionSet, :count)
      expect(flash[:alert]).to eq("You are not authorized to do that")
    end

    it "does not let a student delete a set" do
      log_in(john)

      expect { delete :destroy, params: { id: howdy.id } }.not_to change(QuestionSet, :count)
      expect(flash[:alert]).to eq("You are not authorized to do that")
    end

    it "does not delete a set while one of its sessions is live" do
      Session.start(question_set_id: howdy.id, host: anne)
      log_in(anne)

      expect { delete :destroy, params: { id: howdy.id } }.not_to change(QuestionSet, :count)
      expect(response).to redirect_to(question_sets_path)
      expect(flash[:alert]).to eq("End this set's live session before deleting it")
    end

    it "deletes a set whose sessions have all ended" do
      Session.start(question_set_id: howdy.id, host: anne).end
      log_in(anne)

      expect { delete :destroy, params: { id: howdy.id } }.to change(QuestionSet, :count).by(-1)
    end
  end

  describe "POST #launch_session" do
    it "starts a session for one of the set's courses" do
      add_question(howdy)
      howdy.courses << course
      log_in(anne)

      expect { post :launch_session, params: { id: howdy.id, course_id: course.id } }.to change(Session, :count).by(1)

      expect(Session.order(:id).last.course).to eq(course)
      expect(response).to redirect_to(session_path(Session.order(:id).last))
      expect(flash[:notice]).to eq("Session started")
    end

    it "refuses to start a session without a course" do
      add_question(howdy)
      howdy.courses << course
      log_in(anne)

      expect { post :launch_session, params: { id: howdy.id, course_id: "" } }.not_to change(Session, :count)
      expect(flash[:alert]).to eq("Choose a course before starting a session")
    end

    it "refuses a course the set is not part of" do
      add_question(howdy)
      log_in(anne)

      expect { post :launch_session, params: { id: howdy.id, course_id: course.id } }
        .not_to change(Session, :count)
      expect(flash[:alert]).to eq("That question set isn't part of that course")
    end

    it "refuses a set with no questions" do
      log_in(anne)

      expect { post :launch_session, params: { id: howdy.id } }.not_to change(Session, :count)
      expect(flash[:alert]).to eq("Add at least one question before starting a session")
    end

    it "refuses someone who does not own the set" do
      add_question(physics)
      log_in(anne)

      expect { post :launch_session, params: { id: physics.id } }.not_to change(Session, :count)
      expect(flash[:alert]).to eq("You are not authorized to do that")
    end
  end
end
