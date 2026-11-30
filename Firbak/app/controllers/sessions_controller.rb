class SessionsController < ApplicationController
  before_action :require_login

  def show
    @session = Session.find(params[:id])
    if @session.host_id == current_user.id || (@session.participants.include?(current_user) && current_user.can_give_live_feedback?)
      @host_view = true
      if @session.active?
        #@latest_responses_by_question = {}
        #@session.responses.includes(:choice).order(:created_at, :id).each do |response|
        #  (@latest_responses_by_question[response.question_id] ||= {})[response.user_id] = response
        #end

        @latest_response_by_user = {}
        @session.responses.includes(:question, :choice).order(:created_at, :id).each do |response|
          @latest_response_by_user[response.user_id] = response
        end
      end
    elsif @session.participants.include?(current_user)
      @current_question = @session.current_question_for(current_user) unless @session.ended?
      # #28: the student's most recent answer, so its result and feedback stay on the page after a refresh
      @latest_response = @session.responses.where(user: current_user).order(:created_at, :id).last
      @latest_feedback = if @current_question
                           Feedback.where(
                             session: @session,
                             to_user: current_user,
                             question: @current_question
                           ).order(created_at: :desc, id: :desc).first
                         end
    else
      redirect_to join_session_path, alert: "You are not a participant in this session."
      return
    end
  end

  def new_join
  end

  def join
    code = params[:session_code].to_s
    live_session = Session.find_by(code: code)

    if live_session.nil?
      flash.now[:alert] = "Invalid session code"
      render :new_join, status: :unprocessable_entity
      return
    end

    case live_session.join(current_user, code)
    when :ok
      redirect_to session_path(live_session), notice: "Joined session"
    when :invalid_code
      flash.now[:alert] = "Invalid session code"
      render :new_join, status: :unprocessable_entity
    when :ended
      flash.now[:alert] = "Session has ended"
      render :new_join, status: :unprocessable_entity
    else
      flash.now[:alert] = "Invalid session code"
      render :new_join, status: :unprocessable_entity
    end
  end

  def end_session
    @session = Session.find(params[:id])
    if @session.host_id != current_user.id
      redirect_to join_session_path, alert: "You are not authorized to do that."
      return
    end

    if @session.ended?
      redirect_to summary_session_path(@session), notice: "Session has already ended"
      return
    end
    @session.end
    redirect_to summary_session_path(@session), notice: "Session ended"
  end

  # #32: GET /sessions/:id/summary - host only, once the session has ended
  def summary
    @session = Session.find(params[:id])
    if @session.host_id != current_user.id
      fallback = @session.participants.include?(current_user) ? session_path(@session) : join_session_path
      redirect_to fallback, alert: "You are not authorized to do that."
      return
    end

    unless @session.ended?
      redirect_to session_path(@session), alert: "End the session to see its summary."
      return
    end
    @summary = @session.session_summary
  end

  def leave
    @session = Session.find(params[:id])
    if @session.host_id == current_user.id
      @session.end
      redirect_to question_sets_path, notice: "Session ended."
    else
      redirect_to join_session_path, notice: "You have left the session."
    end
  end

  private

  def require_host
    @session = Session.find(params[:id])
    unless @session.host_id == current_user.id
      redirect_to join_session_path, alert: "You are not authorized to perform this action."
    end
  end
end
