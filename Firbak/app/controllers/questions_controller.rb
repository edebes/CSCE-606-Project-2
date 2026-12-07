class QuestionsController < ApplicationController
  before_action :require_login, :require_instructor
  before_action :set_question_set, only: [ :new, :create ]
  before_action :set_question, only: [ :edit, :update, :destroy ]
  before_action :require_owner

  def new
    @question = @question_set.questions.build
    4.times { @question.choices.build } # Renders 4 blank answer inputs
  end

  def create
    @question = @question_set.questions.build(question_params)
    @question.number = @question_set.questions.maximum(:number).to_i + 1

    if valid_question? && @question.save
      redirect_to edit_question_set_path(@question_set), notice: "Question created."
    else
      # Pad back to 4 choice inputs so the form re-renders with all answer fields.
      (4 - @question.choices.size).times { @question.choices.build }
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    @question.assign_attributes(question_params)

    if valid_question? && @question.save
      redirect_to edit_question_set_path(@question.question_set), notice: "Question updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    question_set = @question.question_set
    if question_set.live_session?
      redirect_to edit_question_set_path(question_set), alert: "End this set's live session before deleting its questions"
      return
    end

    @question.destroy

    # Renumber so the remaining questions stay 1..n (avoids "Question 2 of 1" for students).
    question_set.questions.order(:number).each.with_index(1) do |question, n|
      question.update_column(:number, n) unless question.number == n
    end
    redirect_to edit_question_set_path(question_set), notice: "Question deleted."
  end

  private

  def set_question
    @question = Question.find(params[:id])
  end

  def question_params
    params.require(:question).permit(:body, choices_attributes: [ :id, :body, :correct, :feedback ])
  end

  def set_question_set
    @question_set = QuestionSet.find(params[:question_set_id])
  end

  def require_owner
    owner = (@question_set || @question.question_set).owner
    return if owner == current_user

    redirect_to question_sets_path, alert: "You are not authorized to do that"
  end

  def valid_question?
    # Ignore choices being removed, since they won't exist after save.
    valid = @question.valid?
    unless @question.choices.reject(&:marked_for_destruction?).any?(&:correct)
      @question.errors.add(:base, "Each question must have a correct answer")
      valid = false
    end
    valid
  end
end
