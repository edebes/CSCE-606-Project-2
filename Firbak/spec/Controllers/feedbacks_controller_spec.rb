require "rails_helper"

RSpec.describe FeedbacksController, type: :controller do
  render_views

  # Define all test-wide variables
  let(:instructor) { create_user(role: "instructor", name: "Anne") }
  let(:student) { create_user(role: "student", name: "John") }
  let(:outsider) { create_user(role: "student", name: "Jane") } # Student who is not part of the course
  let(:question_set) { QuestionSet.create!(title: "Math", owner: instructor) }
  let(:question) do
    Question.create!(number: 1, body: "What is 2 + 2?", question_set: question_set)
  end
  let(:live_session) do
    session = Session.create!(
      question_set: question_set,
      host: instructor,
      code: Session.generate_unique_code,
      status: "active"
    )
    session.participants << student # Make sure student is active participant
    session
  end

  before do
    # Make sure instructor is active user
    session[:user_id] = instructor.id
  end

  describe "GET #new" do
    it "renders the feedback form for the selected student and question" do
      get :new, params: {
        session_id: live_session.id,
        question: question.number,
        to: student.id
      }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Send Feedback to John")
      expect(response.body).to include("Feedback for Question 1")
    end

    it "assigns the correct question based on question number" do
      get :new, params: {
        session_id: live_session.id,
        question: question.number,
        to: student.id
      }

      expect(assigns(:question)).to eq(question)
    end

    it "redirects when the question number does not exist" do
      get :new, params: {
        session_id: live_session.id,
        question: 999, # Invalid question number
        to: student.id
      }

      expect(response).to redirect_to(session_path(live_session))
      expect(flash[:alert]).to eq("Question not found.")
    end

    it "rejects a recipient who is not in the session" do
      get :new, params: {
        session_id: live_session.id,
        question: question.number,
        to: outsider.id # The outsider student not in the course
      }

      expect(response).to redirect_to(session_path(live_session))
      expect(flash[:alert]).to eq("#{outsider.name} is not an active participant in this session.")
    end
  end

  describe "POST #send_feedback" do
    let(:feedback_params) do
      {
        session_id: live_session.id,
        question: question.number,
        to: student.id,
        feedback: { content: "Try again" }
      }
    end

    it "creates feedback for the selected student and question" do
      expect do
        post :send_feedback, params: feedback_params
      end.to change(Feedback, :count).by(1)

      feedback = Feedback.order(:id).last
      expect(feedback).to have_attributes(
        session_id: live_session.id,
        to_user_id: student.id,
        from_user_id: instructor.id,
        question_id: question.id,
        content: "Try again"
      )
      expect(response).to redirect_to(session_path(live_session))
    end

    it "does not create feedback when the sender is not authorized" do
      # Students cannot send feedback
      session[:user_id] = student.id

      expect do
        post :send_feedback, params: feedback_params
      end.not_to change(Feedback, :count)

      expect(response).to redirect_to(session_path(live_session))
      expect(flash[:alert]).to eq("You are not authorized to send feedback")
    end

    it "does not create feedback for a recipient who is not in the session" do
      # Make the outsider the recipient
      params = feedback_params.merge(to: outsider.id)

      expect do
        post :send_feedback, params: params
      end.not_to change(Feedback, :count)

      expect(response).to redirect_to(session_path(live_session))
      expect(flash[:alert]).to eq("#{outsider.name} is not an active participant in this session.")
    end

    it "does not create feedback after the session has ended" do
      live_session.update!(status: "ended")

      expect do
        post :send_feedback, params: feedback_params
      end.not_to change(Feedback, :count)

      expect(response).to redirect_to(session_path(live_session))
      expect(flash[:alert]).to eq("Session has ended")
    end

    it "shows the form again when the feedback is blank" do
      params = feedback_params.merge(feedback: { content: "" })

      expect do
        post :send_feedback, params: params
      end.not_to change(Feedback, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Content can&#39;t be blank")
    end
  end

  private

  # Helper function to create user
  def create_user(role:, name:)
    free_id = User.maximum(:id).to_i + 1
    User.create!(
      name: name,
      email: "feedback-#{free_id}@example.com",
      role: role
    )
  end
end
