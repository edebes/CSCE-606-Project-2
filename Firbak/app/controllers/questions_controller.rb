class QuestionsController < ApplicationController
  before_action :require_login, :require_instructor
  before_action :set_question_set, only: [:new, :create]
  before_action :set_question, only: [:edit, :update]
  before_action :require_owner

  def new
    @question = @question_set.questions.build
    4.times { @question.choices.build } # Renders 4 blank answer inputs
  end

  def create
    @question = @question_set.questions.build(question_params)
    @question.number = @question_set.questions.maximum(:number).to_i + 1
    
    if @question.save
      redirect_to edit_question_set_path(@question_set), notice: "Question created."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @question.update(question_params)
      redirect_to edit_question_set_path(@question.question_set), notice: "Question updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_question
    @question = Question.find(params[:id])
  end

  def question_params
    params.require(:question).permit(:body, choices_attributes: [:id, :body, :correct, :feedback])
  end

  def set_question_set
    @question_set = QuestionSet.find(params[:question_set_id])
  end

  def require_owner
    owner = (@question_set || @question.question_set).owner
    return if owner == current_user

    redirect_to question_sets_path, alert: "You are not authorized to do that"
  end

end
