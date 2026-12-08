class SessionsController < ApplicationController
  before_action :require_login

  def show
    @session = Session.find(params[:id])
    # TAs and non-host instructors in the session see the host view so they can monitor and give feedback.
    if @session.host_id == current_user.id || (@session.participants.include?(current_user) && (current_user.can_give_live_feedback? || @session.course&.user_can_give_live_feedback?(current_user)))
      @host_view = true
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
      nil
    end
  end

  # #29 / #31: form where students and TAs type the 4-digit join code.
  def new_join
  end

  # #29: join with a valid code. #31: wrong/blank codes and ended sessions
  # stay on this page with a clear flash so the student isn't stuck guessing.
  def join
    code = params[:session_code].to_s
    live_session = Session.find_by(code: code)

    # Unknown or blank codes share one message — don't leak whether a code exists.
    if live_session.nil?
      flash.now[:alert] = "Invalid session code"
      render :new_join, status: :unprocessable_content
      return
    end

    if live_session.ended?
      flash.now[:alert] = "Session has ended"
      render :new_join, status: :unprocessable_content
    elsif !live_session.course&.member?(current_user)
      # Only members of the session's course may join it.
      flash.now[:alert] = "You must be in this session's course to join it"
      render :new_join, status: :unprocessable_content
    else
      live_session.join(current_user, code)
      redirect_to session_path(live_session), notice: "Joined session"
    end
  end

  # #10: only the host can end an active session. Students/TAs are rejected;
  # ending freezes participation and sends the host to the summary (#32).
  def end_session
    @session = Session.find(params[:id])
    # Host-only: matches the acceptance rule that a student cannot end the session.
    if @session.host_id != current_user.id
      redirect_to join_session_path, alert: "You are not authorized to do that."
      return
    end

    # Pressing End again (or going back) just shows the summary that was already saved.
    if @session.ended?
      redirect_to summary_session_path(@session), notice: "Session has already ended"
      return
    end
    # #32: ending saves the summary snapshot, then the host goes straight to it.
    @session.end
    redirect_to summary_session_path(@session), notice: "Session ended"
  end

  # #32: GET /sessions/:id/summary - host only, once the session has ended
  def summary
    @session = Session.find(params[:id])
    # Only the host sees the class summary; students go back to their session page.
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

  # If the host leaves, the session ends; anyone else just goes back to the join page.
  def leave
    @session = Session.find(params[:id])
    if @session.host_id == current_user.id
      @session.end
      redirect_to question_sets_path, notice: "Session ended."
    else
      redirect_to join_session_path, notice: "You have left the session."
    end
  end
end
