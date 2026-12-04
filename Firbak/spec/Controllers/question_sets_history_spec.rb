require "rails_helper"

# Issue #78 - professor sees past session summaries grouped by question set
RSpec.describe QuestionSetsController, type: :controller do
  def create_user!(name:, email:, role:)
    User.create!(name: name, email: email, role: role,
                 password: "password123", password_confirmation: "password123")
  end

  def past_session(question_set:, host:, code:, answered:, correct:, participants: 2)
    summary = {
      "answered" => answered,
      "participant_count" => participants,
      "questions" => [
        { "number" => 1, "body" => "What is 3 * 2?", "answered" => answered,
          "correct" => correct, "missed" => answered - correct, "choices" => [] }
      ],
      "most_missed" => [
        { "number" => 1, "body" => "What is 3 * 2?", "answered" => answered, "missed" => answered - correct }
      ]
    }
    Session.create!(question_set: question_set, host: host, code: code,
                    status: "ended", summary: summary)
  end

  let!(:host) { create_user!(name: "Anne Host", email: "anne.history@tamu.edu", role: "instructor") }
  let!(:other_instructor) { create_user!(name: "Ian Other", email: "ian.history@tamu.edu", role: "instructor") }
  let!(:ta) { create_user!(name: "Theo TA", email: "theo.history@tamu.edu", role: "ta") }
  let!(:student) { create_user!(name: "Alice Student", email: "alice.history@tamu.edu", role: "student") }

  let!(:my_set) { QuestionSet.create!(title: "Week 5", owner: host) }
  let!(:empty_set) { QuestionSet.create!(title: "Empty Set", owner: host) }
  let!(:other_set) { QuestionSet.create!(title: "Other Set", owner: other_instructor) }

  describe "GET #history" do
    it "redirects a logged-out user to login" do
      get :history

      expect(response).to redirect_to(login_path)
    end

    it "shows an instructor only their own sets, with ended sessions newest first" do
      first = past_session(question_set: my_set, host: host, code: "1111", answered: 1, correct: 0)
      second = past_session(question_set: my_set, host: host, code: "2222", answered: 1, correct: 1)
      Session.create!(question_set: my_set, host: host, code: "9999", status: "active", summary: {})
      past_session(question_set: other_set, host: other_instructor, code: "3333", answered: 1, correct: 1)

      session[:user_id] = host.id
      get :history

      expect(response).to have_http_status(:ok)
      history = assigns(:history)
      expect(history.map { |entry| entry[:question_set] }).to contain_exactly(my_set, empty_set)

      week5 = history.find { |entry| entry[:question_set] == my_set }
      expect(week5[:past_sessions]).to eq([ second, first ])
      expect(week5[:first_accuracy]).to eq(0)
      expect(week5[:latest_accuracy]).to eq(100)
      expect(week5[:accuracy_change]).to eq(100)
    end

    it "redirects a student to the join page" do
      session[:user_id] = student.id
      get :history

      expect(response).to redirect_to(join_session_path)
      expect(flash[:alert]).to eq("You are not authorized to do that.")
    end

    it "redirects a TA to the join page" do
      session[:user_id] = ta.id
      get :history

      expect(response).to redirect_to(join_session_path)
    end

    context "rendered page" do
      render_views

      it "lists session summaries with accuracy, most missed, and a summary link" do
        past_session(question_set: my_set, host: host, code: "1111", answered: 2, correct: 1, participants: 3)
        session[:user_id] = host.id
        get :history

        expect(response.body).to include("Past session summaries")
        expect(response.body).to include("Week 5")
        expect(response.body).to include("1111")
        expect(response.body).to include("50%")
        expect(response.body).to include("What is 3 * 2?")
        expect(response.body).to include("Summary")
        expect(response.body).to include("No past sessions yet for this set")
      end
    end
  end
end
