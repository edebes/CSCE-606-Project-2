class LoginsController < ApplicationController
  def new
  end

  def create
    user = User.find_by(email: params[:email].to_s.strip)
    if user&.authenticate(params[:password].to_s)
      # Start a fresh session on login to prevent session fixation.
      reset_session
      session[:user_id] = user.id
      if user.can_manage_sets?
        redirect_to question_sets_path, notice: "Logged in"
      else
        redirect_to join_session_path, notice: "Logged in"
      end
    else
      flash.now[:alert] = "Invalid email or password"
      render :new, status: :unprocessable_content
    end
  end

  def destroy
    # Logging out ends any live sessions this user hosts so students aren't left in a session with no host.
    Session.where(host_id: current_user.id, status: "active").find_each(&:end) if current_user
    reset_session
    redirect_to login_path, notice: "Logged out"
  end
end
