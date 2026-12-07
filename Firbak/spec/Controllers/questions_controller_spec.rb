require 'rails_helper'

RSpec.describe QuestionsController, type: :controller do
  render_views

  def create_user!(name, email, role)
    User.create!(name: name, email: email, role: role)
  end

  def log_in(user)
    session[:user_id] = user.id
  end

  let!(:anne) { create_user!("Anne", "anne.questions@tamu.edu", "instructor") }
  let!(:ben) { create_user!("Ben", "ben.questions@tamu.edu", "instructor") }
  let!(:john) { create_user!("John", "john.questions@tamu.edu", "student") }

  let!(:question_set) { QuestionSet.create!(title: "Week 5", owner: anne) }
  let!(:question) do
    Question.create!(question_set: question_set, number: 1, body: "What is 3 * 2?").tap do |q|
      q.add_choice(body: "5", correct: false, feedback: "That is 3 + 2")
      q.add_choice(body: "6", correct: true)
    end
  end

  let(:new_question_params) do
    { body: "What is 4 * 4?",
      choices_attributes: { "0" => { body: "16", correct: "1", feedback: "" },
                            "1" => { body: "8", correct: "0", feedback: "That is 4 + 4" },
                            "2" => { body: "", correct: "0", feedback: "" } } }
  end

  describe "access" do
    it "sends a logged-out user to the login page" do
      get :new, params: { question_set_id: question_set.id }
      expect(response).to redirect_to(login_path)
    end

    it "does not let a student in" do
      log_in(john)
      get :edit, params: { id: question.id }

      expect(flash[:alert]).to eq("You are not authorized to do that")
    end

    it "does not let another instructor add a question" do
      log_in(ben)

      expect { post :create, params: { question_set_id: question_set.id, question: new_question_params } }
        .not_to change(Question, :count)
      expect(response).to redirect_to(question_sets_path)
      expect(flash[:alert]).to eq("You are not authorized to do that")
    end

    it "does not let another instructor edit a question" do
      log_in(ben)
      patch :update, params: { id: question.id, question: { body: "Hacked" } }

      expect(question.reload.body).to eq("What is 3 * 2?")
      expect(response).to redirect_to(question_sets_path)
    end

    it "does not let another instructor delete a question" do
      log_in(ben)

      expect { delete :destroy, params: { id: question.id } }.not_to change(Question, :count)
      expect(response).to redirect_to(question_sets_path)
    end
  end

  context "as the set's owner" do
    before { log_in(anne) }

    it "shows the new question form with four answer rows" do
      get :new, params: { question_set_id: question_set.id }

      expect(response).to have_http_status(:ok)
      expect(response.body.scan(/question\[choices_attributes\]\[\d\]\[body\]/).size).to eq(4)
    end

    it "adds a question numbered after the last one, skipping blank choices" do
      expect { post :create, params: { question_set_id: question_set.id, question: new_question_params } }
        .to change(Question, :count).by(1)

      created = question_set.questions.order(:number).last
      expect(created).to have_attributes(number: 2, body: "What is 4 * 4?")
      expect(created.choices.pluck(:body)).to contain_exactly("16", "8")
      expect(created.correct_choice.body).to eq("16")
      expect(response).to redirect_to(edit_question_set_path(question_set))
      expect(flash[:notice]).to eq("Question created.")
    end

    it "shows the form again for a question with no text" do
      expect { post :create, params: { question_set_id: question_set.id, question: { body: "" } } }
        .not_to change(Question, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Body can&#39;t be blank")
    end

    it "shows the edit form with the current choices" do
      get :edit, params: { id: question.id }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("That is 3 + 2")
    end

    it "updates the question and its choices" do
      wrong = question.choices.find_by!(body: "5")
      patch :update, params: { id: question.id,
                               question: { body: "What is 2 * 3?",
                                           choices_attributes: { "0" => { id: wrong.id, body: "7", feedback: "Too high" } } } }

      expect(question.reload.body).to eq("What is 2 * 3?")
      expect(wrong.reload).to have_attributes(body: "7", feedback: "Too high")
      expect(response).to redirect_to(edit_question_set_path(question_set))
      expect(flash[:notice]).to eq("Question updated.")
    end

    it "shows the edit form again for a blank question" do
      patch :update, params: { id: question.id, question: { body: "" } }

      expect(question.reload.body).to eq("What is 3 * 2?")
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Body can&#39;t be blank")
    end

    it "shows the form again, with four answer rows, when no answer is marked correct" do
      params = new_question_params.deep_merge(choices_attributes: { "0" => { correct: "0" } })

      expect { post :create, params: { question_set_id: question_set.id, question: params } }
        .not_to change(Question, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Each question must have a correct answer")
      expect(response.body.scan(/question\[choices_attributes\]\[\d\]\[body\]/).size).to eq(4)
    end

    it "does not save an edit that leaves no answer marked correct" do
      right = question.correct_choice
      patch :update, params: { id: question.id,
                               question: { choices_attributes: { "0" => { id: right.id, body: right.body, correct: "0" } } } }

      expect(right.reload.correct).to be(true)
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Each question must have a correct answer")
    end

    it "deletes the question and returns to the set" do
      expect { delete :destroy, params: { id: question.id } }.to change(Question, :count).by(-1)

      expect(Choice.where(question_id: question.id)).to be_empty
      expect(response).to redirect_to(edit_question_set_path(question_set))
      expect(flash[:notice]).to eq("Question deleted.")
    end

    it "does not delete a question while its set has a live session" do
      Session.start(question_set_id: question_set.id, host: anne)

      expect { delete :destroy, params: { id: question.id } }.not_to change(Question, :count)
      expect(response).to redirect_to(edit_question_set_path(question_set))
      expect(flash[:alert]).to eq("End this set's live session before deleting its questions")
    end

    it "renumbers the questions after the deleted one" do
      second = Question.create!(question_set: question_set, number: 2, body: "What is 4 * 4?")
      third = Question.create!(question_set: question_set, number: 3, body: "What is 5 * 5?")

      delete :destroy, params: { id: question.id }

      expect(second.reload.number).to eq(1)
      expect(third.reload.number).to eq(2)
    end
  end
end
