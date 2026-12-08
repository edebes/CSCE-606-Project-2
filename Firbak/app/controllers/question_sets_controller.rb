class QuestionSetsController < ApplicationController
  before_action :require_login
  before_action :require_instructor, only: [ :new, :create, :edit, :update, :destroy, :launch_session ]
  before_action :set_question_set, only: [ :edit, :update, :destroy, :launch_session ]
  before_action :require_owner, only: [ :edit, :update, :destroy ]

  def new
    @question_set = QuestionSet.new
    render :new
  end

  def create
    @question_set = QuestionSet.new(params.require(:question_set).permit(:title))
    @question_set.owner = current_user
    # Use Question set title and current_user from form
    if @question_set.save
      flash[:success] = "New Question Set successfully added!"
      # if successful, go to edit question set page so user can add questions
      redirect_to edit_question_set_url(@question_set)
    else
      flash.now[:error] = "Question Set creation failed"
      render :new
    end
  end

  def index
    @question_sets = if current_user.can_manage_sets?
                       QuestionSet.where(owner: current_user).includes(:courses).order(:title)
    else
                       QuestionSet.none
    end
    @taught_course_ids = current_user.taught_courses.pluck(:id)
  end

  def edit
    @taught_courses = current_user.taught_courses.order(:name)
  end

  # #78: past (ended) session summaries grouped by question set, so a
  # professor can see how the class has done on each set over time.
  def history
    unless current_user.can_manage_sets?
      redirect_to join_session_path, alert: "You are not authorized to do that."
      return
    end

    # Active sessions stay off this page; only ended runs count toward the trend.
    @history = QuestionSet.where(owner: current_user).order(:title).map do |question_set|
      past_sessions = question_set.sessions.where(status: "ended").order(:updated_at, :id).to_a
      accuracies = past_sessions.map(&:summary_accuracy_percentage).compact

      {
        question_set: question_set,
        past_sessions: past_sessions.reverse, # newest first in the table
        first_accuracy: accuracies.first,
        latest_accuracy: accuracies.last,
        # Nil when a set has fewer than two answered runs — no trend to show yet.
        accuracy_change: accuracies.size >= 2 ? accuracies.last - accuracies.first : nil
      }
    end
  end

  def update
    if @question_set.update(question_set_params)
      redirect_to question_sets_path, notice: "Question set updated"
    else
      @taught_courses = current_user.taught_courses.order(:name)
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    if @question_set.live_session?
      redirect_to question_sets_path, alert: "End this set's live session before deleting it"
      return
    end

    @question_set.destroy
    redirect_to question_sets_path, notice: "Question set deleted"
  end

  # #26: Start session on a set the instructor owns. Empty sets and missing
  # course picks are blocked so students always have something to answer.
  def launch_session
    unless current_user.can_manage_sets? && @question_set.owner == current_user
      flash[:alert] = "You are not authorized to do that"
      redirect_to question_sets_path and return
    end

    if @question_set.questions.none?
      flash[:alert] = "Add at least one question before starting a session"
      redirect_to question_sets_path and return
    end

    if params[:course_id].blank?
      flash[:alert] = "Choose a course before starting a session"
      redirect_to question_sets_path and return
    end

    # So that only a course's members can join, the course must be one you teach and must use this set.
    course = current_user.taught_courses.find_by(id: params[:course_id])
    unless course && @question_set.courses.include?(course)
      flash[:alert] = "That question set isn't part of that course"
      redirect_to question_sets_path and return
    end

    live_session = Session.start(question_set_id: @question_set.id, host: current_user, course: course)
    redirect_to session_path(live_session), notice: "Session started"
  end

  private

  def set_question_set
    @question_set = QuestionSet.find(params[:id])
  end

  # Only the instructor who owns a set may edit it.
  def require_owner
    return if @question_set.owner == current_user

    redirect_to question_sets_path, alert: "You are not authorized to do that"
  end

  # Instructors can only add or remove courses they teach. Links to other instructors' courses aren't
  # in the checkboxes, so they're kept here instead of being dropped from the set.
  def question_set_params
    permitted = params.require(:question_set).permit(:title, course_ids: [])
    return permitted unless permitted.key?(:course_ids)

    taught_ids = current_user.taught_courses.pluck(:id)
    chosen = permitted[:course_ids].compact_blank.map(&:to_i) & taught_ids
    others = @question_set.course_ids - taught_ids
    permitted.merge(course_ids: chosen + others)
  end
end
