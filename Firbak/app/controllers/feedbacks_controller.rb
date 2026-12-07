class FeedbacksController < ApplicationController
  before_action :require_login
  before_action :set_session, only: %i[new send_feedback]
  before_action :set_recipient, only: %i[new send_feedback]
  before_action :authorize_feedback_sender!, only: %i[new send_feedback]
  before_action :authorize_feedback_recipient!, only: %i[new send_feedback]

  # GET /sessions/:session_id/feedback
  # Renders live feedback form for TAs and Instructors
  def new
    @feedback = Feedback.new
    @question = @session
                .question_set
                .questions
                .find_by(
                  number: get_feedback_params[:question]
                )

    return if @question # Question must exist to send feedback for it

    redirect_to session_path(@session), alert: "Question not found."
  end

  # POST /sessions/:session_id/feedback
  # Receives the filled in feedback form and commits new feedback to database
  def send_feedback
    #session = Session.find(feedback_params[:session_id])

    question = @session.question_set.questions.find_by!(
      number: post_feedback_params[:question]
    )

    # No need to check if question exists since feedback will validate the question

    @feedback = Feedback.new(
      session: @session, 
      to_user: @recipient, 
      from_user: current_user, 
      question: question,
      content: post_feedback_params[:content]
    )

    respond_to do |format|
      if @feedback.save
        format.html { redirect_to session_path(@feedback.session), notice: "Feedback was sent successfully" }
      else
        # Something went wrong with creating/saving feedback
        # Most likely, one of the validaitons failed
        format.html { render :new, status: :unprocessable_entity}
      end
    end
  end

  private

  # Helper method to set session variable from passed session id
  def set_session
    @session = Session.find(params[:session_id])
  end

  # Helper method to set recipient from passed "to" parameter
  def set_recipient
    @recipient = User.find(params[:to])
  end

  # Confirms that recipient of feedback is an active user in the session
  def authorize_feedback_recipient!
    return if @session.participants.exists?(id: @recipient.id)

    redirect_to session_path(@session), alert: "#{@recipient.name} is not an active participant in this session."
  end

  # Verifies that feedback can be sent:
  # - Session cannot have ended already
  # - User must be able to give live feedback (i.e., user is a TA or instructor)
  def authorize_feedback_sender!
    if @session.ended?
      redirect_to session_path(@session), alert: "Session has ended"
      return
    end

    allowed = (current_user.can_give_live_feedback? || @session.course&.user_can_give_live_feedback?(current_user)) &&
              (@session.host_id == current_user.id ||
               @session.participants.exists?(id: current_user.id))
    
    return if allowed

    redirect_to session_path(@session), alert: "You are not authorized to send feedback"
  end

  # Expected parameters for POST method
  def post_feedback_params
    top_level = params.permit(:session_id, :question, :to)
    nested = params.expect(feedback: [:content])
    nested.merge(top_level)
  end

  # Expected parameters for GET method
  def get_feedback_params
    params.permit(:session_id, :question, :to)
  end
end
